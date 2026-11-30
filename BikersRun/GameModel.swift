//
//  GameModel.swift
//  BikersRun
//

import SwiftUI
import Combine
import CoreMotion
import AVFoundation

// aqui se guardan los datos de cada carro que va bajando
struct Carro: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let imagen: String
}

@MainActor
final class GameModel: ObservableObject {
    @Published var motoX: CGFloat = 0.5
    @Published var carros: [Carro] = []
    @Published var distancia: Double = 0
    @Published var gameOver = false
    @Published var useGyro = false
    @Published var sensorAvailable = false
    @Published var inclinacion: Double = 0
    // -1 = izquierda, 0 = quieto, 1 = derecha (lo cambian los toques en los lados)
    var direccion: CGFloat = 0
    private let motion = CMMotionManager()
    // aqui va el reproductor del sonido de la moto (sonidoMoto.mp3)
    private var motor: AVAudioPlayer?
    private var active = false
    private var lastTime: Date?
    private var tiempoCarro: Double = 0
    private let imagenes = ["carroAzul", "carroRojo", "carroVerde"]
    private let carriles: [CGFloat] = [0.2, 0.5, 0.8]

    // la velocidad sube poco a poco con la distancia, con un limite
    var velocidad: CGFloat {
        min(0.9, 0.35 + CGFloat(distancia) / 3000)
    }

    func start() {
        active = true
        lastTime = nil
        // aqui se enciende el giroscopio (device motion) si el iphone lo tiene
        sensorAvailable = motion.isDeviceMotionAvailable
        if sensorAvailable && !motion.isDeviceMotionActive {
            motion.deviceMotionUpdateInterval = 1.0 / 60.0
            motion.startDeviceMotionUpdates()
        }
        prepararSonido()
        if !gameOver { motor?.play() }
    }
    func stop() {
        active = false
        lastTime = nil
        direccion = 0
        motion.stopDeviceMotionUpdates()
        motor?.pause()
    }
    // aqui se carga el mp3 de la moto y se pone a repetir sin fin
    private func prepararSonido() {
        guard motor == nil,
              let url = Bundle.main.url(forResource: "sonidoMoto", withExtension: "mp3")
        else { return }
        // .playback hace que suene aunque el iphone este en modo silencio
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        motor = try? AVAudioPlayer(contentsOf: url)
        motor?.numberOfLoops = -1
        motor?.volume = 0.5
        motor?.prepareToPlay()
        if motor == nil { print("no se pudo cargar sonidoMoto.mp3") }
    }
    func move(to x: CGFloat) {
        guard active, !gameOver else { return }
        motoX = min(0.9, max(0.1, x))
    }
    func reset() {
        motoX = 0.5
        carros = []
        distancia = 0
        gameOver = false
        direccion = 0
        tiempoCarro = 0
        lastTime = nil
        // al reiniciar vuelve a sonar la moto
        if active { motor?.play() }
    }
    func tick(_ now: Date) {
        guard active, !gameOver else {
            lastTime = nil
            return
        }
        let elapsed = now.timeIntervalSince(lastTime ?? now)
        let dt = CGFloat(min(0.05, max(0, elapsed)))
        lastTime = now

        // aqui el giroscopio da la inclinacion (roll) del iphone y con eso se mueve la moto
        if let data = motion.deviceMotion {
            inclinacion = data.attitude.roll * 180 / .pi
            if useGyro {
                move(to: 0.5 + CGFloat(data.attitude.roll) * 1.2)
            }
        }
        // si no se usa el giroscopio, la moto se mueve con los toques en los lados
        if !useGyro {
            move(to: motoX + direccion * 0.9 * dt)
        }

        // aqui se suma la distancia recorrida en metros
        distancia += Double(velocidad * dt) * 100

        // aqui se genera un carro nuevo cada cierto tiempo en un carril al azar
        tiempoCarro -= Double(dt)
        if tiempoCarro <= 0 {
            carros.append(Carro(x: carriles.randomElement() ?? 0.5,
                                y: -0.1,
                                imagen: imagenes.randomElement() ?? "carroRojo"))
            tiempoCarro = Double.random(in: 0.7...1.3)
        }

        // los carros bajan y se borran cuando salen de la pantalla
        for i in carros.indices {
            carros[i].y += velocidad * dt
        }
        carros.removeAll { $0.y > 1.1 }

        // aqui se revisa si la moto choca con algun carro
        let moto = CGRect(x: motoX - 0.04, y: 0.81, width: 0.08, height: 0.08)
        for carro in carros {
            let caja = CGRect(x: carro.x - 0.05, y: carro.y - 0.06,
                              width: 0.10, height: 0.12)
            if moto.intersects(caja) {
                gameOver = true
                direccion = 0
                // al chocar se apaga el sonido de la moto
                motor?.stop()
                motor?.currentTime = 0
                return
            }
        }
    }
}
