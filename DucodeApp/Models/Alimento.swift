import Foundation
import SwiftData

@Model
final class Alimento {
    var id: UUID
    var nombre: String
    var proteina: Double // gramos
    var carbohidratos: Double // gramos
    var grasa: Double // gramos
    var calorias: Double
    var cantidadDisponible: Double
    var unidad: String // "g", "ml", "unidad", "porción"
    var fechaAgregado: Date
    var activo: Bool

    var caloriasPorPorcion: Double {
        return calorias
    }

    init(
        nombre: String,
        proteina: Double = 0,
        carbohidratos: Double = 0,
        grasa: Double = 0,
        calorias: Double = 0,
        cantidadDisponible: Double = 1,
        unidad: String = "porción"
    ) {
        self.id = UUID()
        self.nombre = nombre
        self.proteina = proteina
        self.carbohidratos = carbohidratos
        self.grasa = grasa
        self.calorias = calorias
        self.cantidadDisponible = cantidadDisponible
        self.unidad = unidad
        self.fechaAgregado = Date()
        self.activo = true
    }
}

// Alimentos comunes predefinidos
extension Alimento {
    static let ejemplos: [(String, Double, Double, Double, Double)] = [
        // (nombre, proteína, carbos, grasa, calorías por 100g)
        ("Pollo pechuga", 31, 0, 3.6, 165),
        ("Arroz blanco cocido", 2.7, 28, 0.3, 130),
        ("Huevo entero", 13, 1.1, 11, 155),
        ("Avena", 17, 66, 7, 389),
        ("Plátano", 1.1, 23, 0.3, 89),
        ("Aguacate", 2, 9, 15, 160),
        ("Atún en agua", 26, 0, 1, 116),
        ("Pan integral", 13, 41, 3.4, 247),
        ("Leche entera", 3.2, 4.8, 3.3, 61),
        ("Whey protein", 80, 10, 3, 400)
    ]
}
