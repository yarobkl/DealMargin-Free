import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case english = "en"
    case french = "fr"
    case spanish = "es"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: "Use device language"
        case .english: "English"
        case .french: "Français"
        case .spanish: "Español"
        }
    }
}

func tr(_ key: String, _ language: String) -> String {
    let translations: [String: [String]] = [
        "New Deal": ["Nouvelle offre", "Nueva oferta"],
        "Saved Deals": ["Offres enregistrées", "Ofertas guardadas"],
        "Settings": ["Réglages", "Ajustes"],
        "Use device language": ["Langue de l’iPhone ou de l’iPad", "Idioma del dispositivo"],
        "Language": ["Langue", "Idioma"],
        "App language": ["Langue de l’application", "Idioma de la aplicación"],
        "Defaults": ["Valeurs par défaut", "Valores predeterminados"],
        "Currency": ["Devise", "Moneda"],
        "Minimum margin (%)": ["Marge minimale (%)", "Margen mínimo (%)"],
        "Commission (%)": ["Commission (%)", "Comisión (%)"],
        "Privacy": ["Confidentialité", "Privacidad"],
        "Privacy policy": ["Politique de confidentialité", "Política de privacidad"],
        "Client or company (optional)": ["Client ou entreprise (facultatif)", "Cliente o empresa (opcional)"],
        "Offer title (optional)": ["Titre de l’offre (facultatif)", "Título de la oferta (opcional)"],
        "Next": ["Suivant", "Siguiente"],
        "Edit offer": ["Modifier l’offre", "Editar oferta"],
        "Save changes": ["Enregistrer les modifications", "Guardar cambios"],
        "Cancel": ["Annuler", "Cancelar"],
        "Whole percent": ["Pourcentage entier", "Porcentaje entero"],
        "Hundredths of a percent": ["Centièmes de pourcentage", "Centésimas de porcentaje"],
        "Resume offer": ["Reprendre l’offre", "Retomar la oferta"],
        "Your deals stay on this device. DealMargin Free does not require an account or a network connection.": ["Vos offres restent sur cet appareil. Aucun compte ni connexion nécessaire.", "Tus ofertas permanecen en este dispositivo. No se requiere cuenta ni conexión."],
        "Deal inputs": ["Données de l’offre", "Datos de la oferta"],
        "List price": ["Prix de vente initial", "Precio de lista"],
        "Cost price": ["Prix de revient", "Precio de coste"],
        "Quantity": ["Quantité", "Cantidad"],
        "Discount": ["Remise", "Descuento"],
        "Commission": ["Commission", "Comisión"],
        "Minimum margin": ["Marge minimale", "Margen mínimo"],
        "Calculate deal": ["Calculer", "Calcular"],
        "Deal Result": ["Résultat", "Resultado"],
        "Net price": ["Prix net", "Precio neto"],
        "Gross margin": ["Marge brute", "Margen bruto"],
        "Company profit": ["Bénéfice entreprise", "Beneficio empresarial"],
        "Maximum safe discount": ["Remise maximale sûre", "Descuento máximo seguro"],
        "Deal name (optional)": ["Nom de l’offre (facultatif)", "Nombre de oferta (opcional)"],
        "Save deal": ["Enregistrer", "Guardar"],
        "Close": ["Fermer", "Cerrar"],
        "No saved deals": ["Aucune offre enregistrée", "No hay ofertas guardadas"],
        "Your saved calculations will appear here.": ["Vos calculs enregistrés apparaîtront ici.", "Tus cálculos guardados aparecerán aquí."],
        "Untitled deal": ["Offre sans nom", "Oferta sin nombre"],
        "Profit": ["Bénéfice", "Beneficio"],
        "SAFE": ["SÛR", "SEGURO"],
        "REVIEW": ["À VÉRIFIER", "REVISAR"],
        "RISKY": ["RISQUÉ", "ARRIESGADO"],
        "Continue": ["Continuer", "Continuar"],
        "Know your deal before you say yes.": ["Évaluez votre offre avant de dire oui.", "Evalúa tu oferta antes de aceptar."],
        "Done": ["Terminé", "Listo"],
        "Edit": ["Modifier", "Editar"]
    ]
    guard let values = translations[key] else { return key }
    return language == "fr" ? values[0] : language == "es" ? values[1] : key
}
