

#!/bin/bash

if [ $# -eq 0 ]; then
    echo "Hata: Çalıştırılacak bir komut girmediniz."
    echo "Kullanım: $0 <komut>"
    echo "Örnek: $0 mv docker-compose*.yml docker-compose.yml"
    exit 1
fi

USER_COMMAND="$@"

for dir in */; do
    if [ -d "$dir" ]; then
        echo "------------------------------------------"
        echo "Dizin işleniyor: $dir"
        
        # Alt kabuk (subshell) kullanarak dizine gir. 
        # Bu sayede 'cd ..' yapmaya gerek kalmaz, hata olsa bile ana dizin korunur.
        (
            cd "$dir" || exit
            
            # mv komutu özelinde: Eğer hedef dosya yoksa hata basmaması için kontrol ekleyebilirsin
            # veya doğrudan komutu çalıştırabilirsin.
            # Komutu tırnak içinde göndererek joker karakterlerin içeride yorumlanmasını sağlıyoruz.
            eval "$USER_COMMAND" 2>/dev/null
        )
    fi
done

echo "------------------------------------------"
echo "İşlem tamamlandı."