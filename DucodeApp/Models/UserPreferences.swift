import Foundation
import SwiftData

enum Cuisine: String, Codable, CaseIterable, Identifiable {
    case colombiana = "Colombiana"
    case mexicana = "Mexicana"
    case mediterranea = "Mediterránea"
    case asiatica = "Asiática"
    case italiana = "Italiana"
    case americana = "Americana"
    case peruana = "Peruana"
    case sinPreferencia = "Sin preferencia"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .colombiana: return "🇨🇴"
        case .mexicana: return "🌮"
        case .mediterranea: return "🫒"
        case .asiatica: return "🥢"
        case .italiana: return "🍝"
        case .americana: return "🍔"
        case .peruana: return "🇵🇪"
        case .sinPreferencia: return "✨"
        }
    }

    var promptHint: String {
        switch self {
        case .colombiana: return "platos colombianos tradicionales (Bandeja Paisa, Sancocho, Ajiaco, Arepa con Huevo, Arroz con Pollo, Patacones)"
        case .mexicana: return "platos mexicanos (tacos, burritos, pozole, chilaquiles, enchiladas, tinga)"
        case .mediterranea: return "platos mediterráneos (ensaladas griegas, pescados, hummus, falafel, tabule, paella)"
        case .asiatica: return "platos asiáticos (arroz frito, stir-fry, ramen, sushi bowls, pho, curry)"
        case .italiana: return "platos italianos (pastas, risotto, minestrone, pollo a la parmigiana, ensaladas caprese)"
        case .americana: return "platos estilo americano (bowls, hamburguesas magras, ensaladas, BBQ chicken)"
        case .peruana: return "platos peruanos (ceviche, lomo saltado, ají de gallina, causa, arroz chaufa)"
        case .sinPreferencia: return "comida casera saludable internacional, variada"
        }
    }
}

enum DietaryRestriction: String, Codable, CaseIterable, Identifiable {
    case vegetariano = "Vegetariano"
    case vegano = "Vegano"
    case pescetariano = "Pescetariano"
    case sinGluten = "Sin gluten"
    case sinLacteos = "Sin lácteos"
    case bajoCarbo = "Bajo en carbos"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .vegetariano: return "leaf.fill"
        case .vegano: return "carrot.fill"
        case .pescetariano: return "fish.fill"
        case .sinGluten: return "circle.slash"
        case .sinLacteos: return "drop.fill"
        case .bajoCarbo: return "chart.line.downtrend.xyaxis"
        }
    }

    var promptRule: String {
        switch self {
        case .vegetariano: return "sin carne ni pescado (puede incluir huevos y lácteos)"
        case .vegano: return "100% basado en plantas, sin productos animales"
        case .pescetariano: return "sin carnes rojas ni de ave (sí pescado y mariscos)"
        case .sinGluten: return "sin trigo, cebada, centeno (sin pan, pasta común, etc.)"
        case .sinLacteos: return "sin leche, queso, yogurt ni derivados"
        case .bajoCarbo: return "máximo 100g de carbohidratos al día"
        }
    }
}

@Model
final class UserPreferences {
    var id: UUID
    var cuisinesRaw: [String]
    var dietaryRaw: [String]
    var allergies: String
    var dislikes: String
    // Opcional para que SwiftData maneje migración lightweight con filas existentes
    var extraNotes: String?
    var fechaCreacion: Date

    var cuisines: [Cuisine] {
        cuisinesRaw.compactMap { Cuisine(rawValue: $0) }
    }

    var dietary: [DietaryRestriction] {
        dietaryRaw.compactMap { DietaryRestriction(rawValue: $0) }
    }

    /// Acceso seguro - devuelve string vacío si nunca se llenó
    var extraNotesText: String {
        get { extraNotes ?? "" }
        set { extraNotes = newValue.isEmpty ? nil : newValue }
    }

    init(
        cuisines: [Cuisine] = [.sinPreferencia],
        dietary: [DietaryRestriction] = [],
        allergies: String = "",
        dislikes: String = "",
        extraNotes: String = ""
    ) {
        self.id = UUID()
        self.cuisinesRaw = cuisines.map { $0.rawValue }
        self.dietaryRaw = dietary.map { $0.rawValue }
        self.allergies = allergies
        self.dislikes = dislikes
        self.extraNotes = extraNotes.isEmpty ? nil : extraNotes
        self.fechaCreacion = Date()
    }

    func update(cuisines: [Cuisine], dietary: [DietaryRestriction], allergies: String, dislikes: String, extraNotes: String = "") {
        self.cuisinesRaw = cuisines.map { $0.rawValue }
        self.dietaryRaw = dietary.map { $0.rawValue }
        self.allergies = allergies
        self.dislikes = dislikes
        self.extraNotes = extraNotes.isEmpty ? nil : extraNotes
    }
}
