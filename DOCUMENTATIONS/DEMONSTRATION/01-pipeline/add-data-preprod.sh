#!/bin/bash

# Script pour ajouter des données de test dans AddressBook Preprod
# Utilisation: ./add-data-preprod.sh

URL="https://tornado-preprod.k3s.local/addresses"

echo "Ajout de données de test dans AddressBook Preprod..."

# Données pour l'environnement Preprod
DATA1=$(cat <<'EOF'
{
    "full_name": "Alice Dupont (Preprod)",
    "addresses": [
        {
            "kind": "work",
            "building_name": "Bureau Preprod",
            "street_name": "Rue de la Demo",
            "locality": "Quartier Test",
            "city": "Paris",
            "pincode": 75001,
            "country": "France"
        },
        {
            "kind": "home",
            "building_name": "Appartement",
            "street_name": "Rue des Développeurs",
            "locality": "Centre Ville",
            "city": "Lyon",
            "pincode": 69000,
            "country": "France"
        }
    ]
}
EOF
)

DATA2=$(cat <<'EOF'
{
    "full_name": "Bob Martin (Preprod)",
    "addresses": [
        {
            "kind": "work",
            "building_name": "OpenSpace Preprod",
            "street_name": "Avenue des Tests",
            "locality": "Zone Industrielle",
            "city": "Toulouse",
            "pincode": 31000,
            "country": "France"
        }
    ]
}
EOF
)

DATA3=$(cat <<'EOF'
{
    "full_name": "Claire Bernard (Preprod)",
    "addresses": [
        {
            "kind": "home",
            "building_name": "Maison",
            "street_name": "Chemin des Démos",
            "locality": "Banlieue",
            "city": "Marseille",
            "pincode": 13000,
            "country": "France"
        },
        {
            "kind": "work",
            "building_name": "Cabinet",
            "street_name": "Boulevard des Intégrations",
            "locality": "Centre",
            "city": "Nice",
            "pincode": 6000,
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

echo "Vérification des données ajoutées..."
curl -k "$URL"

echo ""
echo "Script terminé. Données Preprod ajoutées."
