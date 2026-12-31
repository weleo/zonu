#!/bin/bash
# Writes what macOS itself shows of Zonu, beyond English and German: ./mac/lproj.sh NAME DIR makes DIR/fr.lproj and so on.
# mac/bundle.sh runs it. The names of the folders are those of CFBundleLocalizations in mac/Info.plist.
set -euo pipefail
name=$1
folder() { # LANGUAGE "ADD TO" "WHY IT ASKS FOR A LINK"
  mkdir -p "$dir/$1.lproj"
  printf '"Add to %s" = "%s";\n' "$name" "$2" > "$dir/$1.lproj/ServicesMenu.strings"
  printf 'NSAppleEventsUsageDescription = "%s";\n' "$3" > "$dir/$1.lproj/InfoPlist.strings"
}
dir=$2
folder fr "Ajouter à $name" "$name demande un lien vers ce que vous avez ouvert quand vous appelez la saisie rapide avec un lien."
folder it "Aggiungi a $name" "$name chiede un link a ciò che hai aperto quando richiami l’inserimento rapido con un link."
folder es "Añadir a $name" "$name pide un enlace a lo que tienes abierto cuando usas la entrada rápida con un enlace."
folder ru "Добавить в $name" "$name запрашивает ссылку на то, что у вас открыто, когда вы вызываете быстрый ввод со ссылкой."
folder ja "${name}に追加" "リンク付きのクイック入力を呼び出したとき、$name は開いている項目へのリンクを取得します。"
folder zh-Hans "添加到 $name" "使用带链接的快速添加时，$name 会获取你当前打开内容的链接。"
folder zh-Hant "加入 $name" "使用帶連結的快速加入時，$name 會取得你目前開啟內容的連結。"
