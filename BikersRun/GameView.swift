//
//  GameView.swift
//  BikersRun
//

import SwiftUI
import SwiftData
import Combine

// pantalla del juego, muy parecida a la de space invaders
struct GameView: View {
    let corredor: Corredor
    @StateObject private var game = GameModel()
    @Environment(\.scenePhase) private var phase
    @Environment(\.modelContext) private var context
    @State private var nuevoRecord = false
    private let clock = Timer.publish(every: 1.0 / 60.0,
        on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Distancia: \(Int(game.distancia)) m")
                Spacer()
                Text("Récord: \(corredor.record) m")
            }
            .font(.headline)
            Toggle("Usar giroscopio", isOn: $game.useGyro)
                .disabled(!game.sensorAvailable)
            Text(game.sensorAvailable
                 ? "Inclinación: \(Int(game.inclinacion))°"
                 : "Giroscopio no disponible en este dispositivo")
                .font(.caption)
            board
            Text(game.useGyro
                 ? "Inclina el iPhone para moverte."
                 : "Mantén presionado el lado izquierdo o derecho para moverte.")
                .font(.caption)
        }
        .padding()
        .navigationTitle(corredor.nombre)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if phase == .active { game.start() } }
        .onDisappear { game.stop() }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .active { game.start() }
            else { game.stop() }
        }
        .onReceive(clock) { game.tick($0) }
        .onChange(of: game.gameOver) { _, terminado in
            if terminado { guardarRecord() }
        }
    }

    // aqui se guarda el record del corredor si lo supero
    private func guardarRecord() {
        let metros = Int(game.distancia)
        if metros > corredor.record {
            corredor.record = metros
            nuevoRecord = true
            try? context.save()
        }
    }

    private var board: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // la carretera con sus lineas
                Color(white: 0.25)
                ForEach([CGFloat(0.35), 0.65], id: \.self) { linea in
                    Rectangle()
                        .fill(Color.white.opacity(0.5))
                        .frame(width: 3, height: h)
                        .position(x: linea * w, y: h / 2)
                }
                ForEach(game.carros) { carro in
                    Image(carro.imagen)
                        .resizable().scaledToFit()
                        .frame(width: w * 0.16, height: h * 0.14)
                        .position(x: carro.x * w, y: carro.y * h)
                }
                Image("moto")
                    .resizable().scaledToFit()
                    .frame(width: w * 0.22, height: h * 0.16)
                    .position(x: game.motoX * w, y: h * 0.85)
            }
            .clipped()
            .contentShape(Rectangle())
            // aqui se detecta si se presiona el lado izquierdo o derecho de la pantalla
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    game.direccion = value.location.x < w / 2 ? -1 : 1
                }
                .onEnded { _ in
                    game.direccion = 0
                })
            .overlay {
                if game.gameOver {
                    VStack(spacing: 12) {
                        Text("GAME OVER").font(.largeTitle.bold())
                        Text("Distancia conducida: \(Int(game.distancia)) m")
                        if nuevoRecord {
                            Text("¡Nuevo récord!").foregroundStyle(.yellow)
                        }
                        Button("Reiniciar") {
                            nuevoRecord = false
                            game.reset()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                    .background(Color.black.opacity(0.8))
                    .cornerRadius(12)
                }
            }
        }
    }
}
