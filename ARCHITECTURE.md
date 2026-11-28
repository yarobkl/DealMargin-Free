# DealMargin Free — architecture validée

## Statut

- Version de cadrage : 1.0
- Date : 28 novembre 2026
- Produit : application iOS native Apple pour commerciaux
- Distribution initiale : gratuite, sans compte, sans publicité, sans abonnement, sans limite
- Données : locales par défaut, hors ligne, SwiftData ; aucune API ni serveur requis
- IA : absente du périmètre V1
- Langues V1 : anglais, français, espagnol

## Promesse

Répondre immédiatement à la question : « Puis-je accorder cette remise sans perdre ma marge ou ma commission ? »

## Périmètre gelé — cinq écrans uniquement

1. **Language / Welcome** — choix English, Français ou Español et accès à l’application.
2. **New Deal** — saisie du prix catalogue, coût, quantité, remise, commission et marge minimale.
3. **Deal Result** — prix final, marge brute, commission, bénéfice entreprise, remise maximale sûre et statut `SAFE`, `REVIEW` ou `RISKY`.
4. **Saved Deals** — historique local des simulations enregistrées, avec ouverture et suppression.
5. **Settings** — langue, devise, règles de calcul et lien d’information sur la confidentialité locale.

Aucun chatbot, aucune génération de texte, aucun scan, aucun QR code, aucune connexion obligatoire et aucun module commercial additionnel en V1.

## Calcul déterministe

Les calculs sont réalisés par un service Swift pur, testable sans interface :

- `grossPrice = listPrice × quantity`
- `discountAmount = grossPrice × discountRate`
- `netPrice = grossPrice − discountAmount`
- `totalCost = costPrice × quantity`
- `grossMargin = netPrice − totalCost`
- `marginRate = grossMargin ÷ netPrice`
- `commissionAmount = netPrice × commissionRate`
- `companyProfit = grossMargin − commissionAmount`
- `maxSafeDiscount` respecte la marge minimale configurée et la commission.

Règles de statut : `SAFE` si la marge et le bénéfice respectent les seuils ; `REVIEW` si le résultat est proche d’un seuil ; `RISKY` si un seuil est franchi. Les seuils sont explicites et modifiables dans Settings.

## Modèle local

- `Deal`: identifiant, date, nom facultatif, devise, valeurs d’entrée, valeurs calculées, statut.
- `AppSettings`: langue, devise, marge minimale, taux de commission par défaut.
- Persistance : SwiftData local-first ; migration versionnée avant toute évolution de schéma.

## Organisation SwiftUI inspirée de QR Permanent

```text
DealMarginFree/
├── App/
│   └── DealMarginFreeApp.swift
├── Models/
│   ├── Deal.swift
│   └── AppSettings.swift
├── Services/
│   └── DealCalculator.swift
├── Views/
│   ├── LanguageView.swift
│   ├── NewDealView.swift
│   ├── DealResultView.swift
│   ├── SavedDealsView.swift
│   └── SettingsView.swift
├── Utilities/
│   ├── AppTheme.swift
│   └── Localization.swift
└── Tests/
    └── DealCalculatorTests.swift
```

## Garde-fous de livraison

- 100 % SwiftUI et frameworks Apple ; pas de Capacitor, React Native ou dépendance IA.
- Interface accessible : Dynamic Type, VoiceOver, contrastes et zones tactiles conformes.
- États couverts : première utilisation, formulaire vide, erreur de saisie, résultat sûr, résultat à revoir, résultat risqué et historique vide.
- Tests obligatoires : calculs, divisions par zéro, valeurs négatives, arrondis monétaires, changements de langue et persistance locale.
- La compilation et l’envoi TestFlight seront exécutés sur macOS/Xcode Cloud ; l’environnement actuel est Linux et ne peut pas produire un build iOS local.

## Décision suivante

Créer le dépôt dédié `DealMargin-Free` sous le compte GitHub Yaro, puis ajouter les cinq écrans et le moteur de calcul dans cette structure. Aucun dépôt existant ne sera réutilisé pour éviter de mélanger DealMargin avec QR Permanent ou COVI.
