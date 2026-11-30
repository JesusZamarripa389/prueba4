//
//  ContentView.swift
//  BikersRun
//

import SwiftUI
import SwiftData

// pantalla principal: muestra el corredor elegido y los botones del menu
struct ContentView: View {
    @Query(sort: \Corredor.nombre) private var corredores: [Corredor]
    // aqui se recuerda que corredor esta elegido aunque se cierre la app
    @AppStorage("corredorElegido") private var elegido = ""

    private var corredor: Corredor? {
        corredores.first { $0.codigo.uuidString == elegido }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("BIKERS RUN").font(.largeTitle.bold())
                Image("moto")
                    .resizable().scaledToFit()
                    .frame(height: 180)
                if let corredor {
                    FotoCorredor(foto: corredor.foto, tamano: 80)
                    Text(corredor.nombre).font(.title2)
                    Text("Récord: \(corredor.record) m")
                    NavigationLink("Jugar") {
                        GameView(corredor: corredor)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Text("Elige o crea un corredor para poder jugar.")
                        .multilineTextAlignment(.center)
                }
                NavigationLink("Corredores") {
                    CorredoresView()
                }
                .buttonStyle(.bordered)
                Spacer()
            }
            .padding()
        }
        // aqui va el pie de pantalla, se ve en todas las pantallas del menu
        .safeAreaInset(edge: .bottom) {
            Text("Jesús Zamarripa, Mario Moreno")
                .font(.caption2)
                .opacity(0.6)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Corredor.self, inMemory: true)
}
