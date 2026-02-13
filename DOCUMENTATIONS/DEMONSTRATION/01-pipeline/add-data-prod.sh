#!/bin/bash

# Script pour ajouter des données de test dans AddressBook Production
# Utilisation: ./add-data-prod.sh

URL="https://tornado.k3s.local/addresses"

echo "Ajout de données de test dans AddressBook Production..."

# Données pour l'environnement Production (différentes de Preprod)
DATA1=$(cat <<'EOF'
{
    "full_name": "Jean Dubois (Prod)",
    "addresses": [
        {
            "kind": "work",
            "building_name": "Siège Social",
            "street_name": "Avenue des Affaires",
            "locality": "La Défense",
            "city": "Paris",
            "pincode": 92400,
            "country": "France"
        },
        {
            "kind": "home",
            "building_name": "Résidence",
            "street_name": "Rue de la Paix",
            "locality": "Quartier Historique",
            "city": "Versailles",
            "pincode": 78000,
            "country": "France"
        }
    ]
}
EOF
)

DATA2=$(cat <<'EOF'
{
    "full_name": "Marie Leroy (Prod)",
    "addresses": [
        {
            "kind": "work",
            "building_name": "Centre de Recherche",
            "street_name": "Boulevard de l'Innovation",
            "locality": "Parc Technologique",
            "city": "Grenoble",
            "pincode": 38000,
            "country": "France"
        }
    ]
}
EOF
)

DATA3=$(cat <<'EOF'
{
    "full_name": "Pierre Moreau (Prod)",
    "addresses": [
        {
            "kind": "home",
            "building_name": "Villa",
            "street_name": "Chemin des Collines",
            "locality": "Quartier Résidentiel",
            "city": "Cannes",
            "pincode": 6150,
            "country": "France"
        },
        {
            "kind": "work",
            "building_name": "Agence",
            "street_name": "Rue du Commerce",
            "locality": "Centre Ville",
            "city": "Strasbourg",
            "pincode": 67000,
            "country": "France"
        }
    ]
}
EOF
)

DATA4=$(cat <<'EOF'
{
    "full_name": "Sophie Petit (Prod)",
    "addresses": [
        {
            "kind": "work",
            "building_name": "Laboratoire",
            "street_name": "Avenue de la Science",
            "locality": "Campus Universitaire",
            "city": "Montpellier",
            "pincode": 34000,
            "country": "France"
        },
        {
            "kind": "home",
            "building_name": "Appartement",
            "street_name": "Place de la Comédie",
            "locality": "Centre Historique",
            "city": "Bordeaux",
            "pincode": 33000,
            "country": "France"
        }
    ]
}
EOF
)

# Fonction pour ajouter une adresse
add_address() {
    local data="$1"
    echo "Ajout d'une adresse..."
    response=$(curl -k -s -w "\nHTTP_STATUS:%{http_code}" -X POST "$URL" \
         -H "Content-Type: application/json" \
         -d "$data" \
         --connect-timeout 10 \
         --max-time 30)
    
    http_status=$(echo "$response" | grep "HTTP_STATUS:" | cut -d: -f2)
    body=$(echo "$response" | sed '/HTTP_STATUS:/d')
    
    if [ "$http_status" -eq 201 ]; then
        echo " ✓ Adresse ajoutée avec succès (HTTP $http_status)"
    else
        echo " ✗ Échec de l'ajout (HTTP $http_status): $body"
    fi
    echo ""
}

# Ajouter les données
add_address "$DATA1"
add_address "$DATA2"
add_address "$DATA3"
add_address "$DATA4"

echo "Vérification des données ajoutées..."
curl -k "$URL"

echo ""
echo "Script terminé. Données Production ajoutées."