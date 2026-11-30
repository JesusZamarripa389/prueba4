//
//  Corredor.swift
//  BikersRun
//

import Foundation
import SwiftData

// aqui se define el corredor que se guarda en el telefono con swiftdata
@Model
final class Corredor {
    var codigo: UUID
    var nombre: String
    var record: Int
    // la foto se guarda como datos, fuera de la tabla para no hacerla pesada
    @Attribute(.externalStorage) var foto: Data?

    init(nombre: String, foto: Data?) {
        self.codigo = UUID()
        self.nombre = nombre
        self.record = 0
        self.foto = foto
    }
}
