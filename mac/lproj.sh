#!/bin/bash
# Writes what macOS itself shows of Zonu, beyond English and German: ./mac/lproj.sh NAME DIR makes DIR/fr.lproj and so on.
# mac/bundle.sh runs it. The names of the folders are those of CFBundleLocalizations in mac/Info.plist.
set -euo pipefail
name=$1
folder() { # LANGUAGE "ADD TO" "WHY IT ASKS FOR A LINK" "WHY IT ASKS FOR THE CAMERA"
  mkdir -p "$dir/$1.lproj"
  printf '"Add to %s" = "%s";\n' "$name" "$2" > "$dir/$1.lproj/ServicesMenu.strings"
  printf 'NSAppleEventsUsageDescription = "%s";\nNSCameraUsageDescription = "%s";\n' "$3" "$4" > "$dir/$1.lproj/InfoPlist.strings"
}
dir=$2
folder fr "Ajouter à $name" "$name demande un lien vers ce que vous avez ouvert quand vous appelez la saisie rapide avec un lien." "$name a besoin de la caméra pour scanner le code de votre numéro de synchronisation. L’image reste sur ce Mac."
folder it "Aggiungi a $name" "$name chiede un link a ciò che hai aperto quando richiami l’inserimento rapido con un link." "$name ha bisogno della fotocamera per scansionare il codice del tuo numero di sincronizzazione. L’immagine resta su questo Mac."
folder es "Añadir a $name" "$name pide un enlace a lo que tienes abierto cuando usas la entrada rápida con un enlace." "$name necesita la cámara para escanear el código de tu número de sincronización. La imagen se queda en este Mac."
folder ru "Добавить в $name" "$name запрашивает ссылку на то, что у вас открыто, когда вы вызываете быстрый ввод со ссылкой." "$name нужна камера, чтобы отсканировать код вашего номера синхронизации. Изображение остаётся на этом Mac."
folder ja "${name}に追加" "リンク付きのクイック入力を呼び出したとき、$name は開いている項目へのリンクを取得します。" "${name}は同期番号のコードをスキャンするためにカメラを使用します。画像はこのMacから送信されません。"
folder zh-Hans "添加到 $name" "使用带链接的快速添加时，$name 会获取你当前打开内容的链接。" "$name 需要使用摄像头扫描你的同步号码二维码。图像只留在这台 Mac 上。"
folder zh-Hant "加入 $name" "使用帶連結的快速加入時，$name 會取得你目前開啟內容的連結。" "$name 需要使用相機掃描你的同步號碼條碼。影像只留在這部 Mac 上。"
