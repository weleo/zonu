#!/usr/bin/env python3
"""Takes core/sync_words.blood as #87/main have it (nine languages) and puts the texts of #155 into it.  words87.py THEIRS OUT"""
import sys, re
t=open(sys.argv[1]).read()
def say(ind, en, de, fr, it, es, ru, ja, hans, hant):
    return f'l.say("{en}", "{de}",\n{ind}    fr: "{fr}", it: "{it}", es: "{es}", ru: "{ru}", ja: "{ja}", hans: "{hans}", hant: "{hant}")'
def fn(head, *x): return f'pub fn Lang.{head}(l: zonu.Lang) -> str {{ ' + say('', *x) + ' }\n'
def arm(p, *x): return f'        {p} => ' + say('        ', *x) + '\n'
def once(a, b):
    global t
    assert t.count(a) == 1, (t.count(a), a[:80])
    t = t.replace(a, b)
def whole(name):
    m = re.search(r'pub fn Lang\.%s\(l: zonu\.Lang\) -> str \{.*? \}\n' % name, t, re.S); assert m, name
    return m.group(0)

once('pub fn Lang.sync_slow(', '/// Why nothing was saved, in the sentence of `trouble_save`.\n' + fn('sync_disk',
  "the disk may be full", "vielleicht ist die Festplatte voll", "le disque est peut-être plein", "il disco potrebbe essere pieno", "puede que el disco esté lleno",
  "возможно, диск заполнен", "ディスクがいっぱいの可能性があります", "磁盘可能已满", "磁碟可能已滿") + '\npub fn Lang.sync_slow(')

note = fn('sync_never', "Not synced since Zonu started", "Seit dem Start von Zonu noch nicht synchronisiert", "Pas encore synchronisé depuis l’ouverture de Zonu",
  "Non ancora sincronizzato dall’apertura di Zonu", "Sin sincronizar desde que se abrió Zonu", "С запуска Zonu синхронизации ещё не было", "Zonuを開いてからまだ同期していません", "Zonu 打开后尚未同步", "Zonu 開啟後尚未同步")
note += '''
/// Beside how things stand. Each says what it means and what to do about it.
pub fn Lang.sync_note(l: zonu.Lang, note: zonu.sync_pane.Note) -> str {
    match note {
'''
note += arm('.Unsaved', "Zonu can’t save your to-dos on this Mac right now. Make some room on the disk, and leave Zonu open until then.",
  "Zonu kann deine To-dos auf diesem Mac gerade nicht sichern. Schaff etwas Platz auf der Festplatte und lass Zonu bis dahin offen.",
  "Zonu ne peut pas enregistrer vos tâches sur ce Mac pour le moment. Libérez de l’espace sur le disque et laissez Zonu ouvert d’ici là.",
  "Al momento Zonu non riesce a salvare le tue attività su questo Mac. Libera un po’ di spazio sul disco e fino ad allora lascia Zonu aperto.",
  "Ahora mismo Zonu no puede guardar tus tareas en este Mac. Libera espacio en el disco y deja Zonu abierto hasta entonces.",
  "Сейчас Zonu не может сохранить ваши задачи на этом Mac. Освободите место на диске и до тех пор не закрывайте Zonu.",
  "今、このMacにタスクを保存できません。ディスクの空き容量を増やし、それまでZonuを開いたままにしてください。",
  "Zonu 目前无法在这台 Mac 上存储你的待办事项。请腾出一些磁盘空间，在此之前不要退出 Zonu。",
  "Zonu 目前無法在這部 Mac 上儲存你的待辦事項。請騰出一些磁碟空間，在此之前不要結束 Zonu。")
note += arm('.WentBack', "The server had lost something. This Mac sends what it has again. Open Zonu once on your other devices too, so that nothing is missing.",
  "Auf dem Server ging etwas verloren. Dieser Mac sendet nochmals, was er hat. Öffne Zonu auch auf deinen anderen Geräten einmal, damit nichts fehlt.",
  "Le serveur a perdu quelque chose. Ce Mac renvoie ce qu’il a. Ouvrez aussi Zonu une fois sur vos autres appareils, pour que rien ne manque.",
  "Il server ha perso qualcosa. Questo Mac invia di nuovo quello che ha. Apri Zonu una volta anche sugli altri dispositivi, così non manca nulla.",
  "El servidor perdió algo. Este Mac vuelve a enviar lo que tiene. Abre Zonu una vez también en tus otros dispositivos para que no falte nada.",
  "На сервере что-то потерялось. Этот Mac снова отправляет то, что у него есть. Откройте Zonu один раз и на других устройствах, чтобы ничего не пропало.",
  "サーバで一部のデータが失われました。このMacにあるものをもう一度送信します。不足が出ないように、ほかのデバイスでも一度Zonuを開いてください。",
  "服务器丢失了一些内容。这台 Mac 会重新发送它所拥有的内容。请在其他设备上也打开一次 Zonu，以免有所遗漏。",
  "伺服器遺失了一些內容。這部 Mac 會重新傳送它所擁有的內容。請在其他裝置上也開啟一次 Zonu，以免有所遺漏。")
note += arm('.Long { todos: 1 }', "One to-do has a text that is too long to sync. It stays on this Mac until you shorten it.",
  "Ein To-do hat einen Text, der zum Synchronisieren zu lang ist. Er bleibt auf diesem Mac, bis du ihn kürzt.",
  "Une tâche contient un texte trop long pour être synchronisé. Il reste sur ce Mac jusqu’à ce que vous le raccourcissiez.",
  "Un’attività ha un testo troppo lungo per essere sincronizzato. Resta su questo Mac finché non lo accorci.",
  "Una tarea tiene un texto demasiado largo para sincronizarse. Se queda en este Mac hasta que lo acortes.",
  "В одной задаче текст слишком длинный для синхронизации. Он останется на этом Mac, пока вы его не сократите.",
  "1件のタスクに、長すぎて同期できないテキストがあります。短くするまで、このMacにだけ残ります。",
  "有 1 个待办事项的文本过长，无法同步。在你缩短之前，它只保留在这台 Mac 上。",
  "有 1 個待辦事項的文字過長，無法同步。在你縮短之前，它只保留在這部 Mac 上。")
note += arm('.Long { todos }', "${l.todos(todos)} have a text that is too long to sync. It stays on this Mac until you shorten it.",
  "${l.todos(todos)} haben einen Text, der zum Synchronisieren zu lang ist. Er bleibt auf diesem Mac, bis du ihn kürzt.",
  "${l.todos(todos)} contiennent un texte trop long pour être synchronisé. Il reste sur ce Mac jusqu’à ce que vous le raccourcissiez.",
  "${l.todos(todos)} hanno un testo troppo lungo per essere sincronizzato. Resta su questo Mac finché non lo accorci.",
  "${l.todos(todos)} tienen un texto demasiado largo para sincronizarse. Se queda en este Mac hasta que lo acortes.",
  "Текст слишком длинный для синхронизации: ${l.todos(todos)}. Он останется на этом Mac, пока вы его не сократите.",
  "${l.todos(todos)}に、長すぎて同期できないテキストがあります。短くするまで、このMacにだけ残ります。",
  "有 ${l.todos(todos)}的文本过长，无法同步。在你缩短之前，它只保留在这台 Mac 上。",
  "有 ${l.todos(todos)}的文字過長，無法同步。在你縮短之前，它只保留在這部 Mac 上。")
note += '    }\n}\n' + fn('sync_seen', "Got it", "Verstanden", "Compris", "Ho capito", "Entendido", "Понятно", "OK", "知道了", "知道了")
once(whole('sync_never'), note)

def body(name): # the l.say(…) of a one-line function of theirs
    w = whole(name); return w[w.index('l.say('):w.rindex(' }')]
ti, te = body('sync_locked_title'), body('sync_locked_text')
ind='    '
once(whole('sync_locked_title') , 'pub fn Lang.sync_locked_title(l: zonu.Lang, disk: bool) -> str {\n    if disk { return ' + say(ind,
  "A file of sync can’t be read", "Eine Datei von Sync lässt sich nicht lesen", "Un fichier de synchronisation est illisible", "Impossibile leggere un file della sincronizzazione",
  "No se puede leer un archivo de sincronización", "Не удаётся прочитать файл синхронизации", "同期のファイルを読み込めません", "无法读取同步文件", "無法讀取同步檔案") + ' }\n    ' + ti.replace('\n','\n    ') + '\n}\n')
once(whole('sync_locked_text'), 'pub fn Lang.sync_locked_text(l: zonu.Lang, disk: bool) -> str {\n    if disk { return ' + say(ind,
  "The file “zonu-sync.on” beside your to-dos says whether sync is on, and Zonu can’t read it right now. Nothing syncs until then. Your number stays in the Keychain, and your to-dos are safe.",
  "Die Datei «zonu-sync.on» neben deinen To-dos sagt, ob Sync an ist, und Zonu kann sie gerade nicht lesen. Bis dahin wird nichts synchronisiert. Deine Nummer bleibt im Schlüsselbund, und deine To-dos sind sicher.",
  "Le fichier «\\u{a0}zonu-sync.on\\u{a0}», à côté de vos tâches, indique si la synchronisation est activée, et Zonu ne peut pas le lire pour le moment. D’ici là, rien ne se synchronise. Votre numéro reste dans le trousseau et vos tâches sont en sécurité.",
  "Il file “zonu-sync.on” accanto alle tue attività indica se la sincronizzazione è attiva e al momento Zonu non riesce a leggerlo. Fino ad allora non si sincronizza nulla. Il tuo numero resta nel portachiavi e le tue attività sono al sicuro.",
  "El archivo “zonu-sync.on”, junto a tus tareas, indica si la sincronización está activada y ahora mismo Zonu no puede leerlo. Hasta entonces no se sincroniza nada. Tu número sigue en el llavero y tus tareas están a salvo.",
  "Файл «zonu-sync.on» рядом с вашими задачами указывает, включена ли синхронизация, и сейчас Zonu не может его прочитать. До тех пор ничего не синхронизируется. Ваш номер остаётся в Связке ключей, а задачи в сохранности.",
  "タスクと同じ場所にあるファイル「zonu-sync.on」に同期がオンかどうかが記録されていますが、今は読み込めません。読み込めるまで同期は行われません。番号はキーチェーンに残り、タスクは安全です。",
  "待办事项旁边的文件“zonu-sync.on”记录同步是否打开，Zonu 目前无法读取它。在此之前不会同步。你的号码仍在钥匙串中，待办事项是安全的。",
  "待辦事項旁邊的檔案「zonu-sync.on」記錄同步是否開啟，Zonu 目前無法讀取它。在此之前不會同步。你的號碼仍在鑰匙圈中，待辦事項是安全的。") + ' }\n    ' + te.replace('\n','\n    ') + '\n}\n')

new = arm('.Unerased', "The server didn’t confirm that it deleted everything. Sync goes on here. Try again later.",
  "Der Server hat das Löschen nicht bestätigt. Sync läuft hier weiter. Versuch es später nochmals.",
  "Le serveur n’a pas confirmé la suppression. La synchronisation continue ici. Réessayez plus tard.",
  "Il server non ha confermato l’eliminazione. Qui la sincronizzazione continua. Riprova più tardi.",
  "El servidor no ha confirmado la eliminación. Aquí la sincronización continúa. Inténtalo más tarde.",
  "Сервер не подтвердил удаление. Здесь синхронизация продолжается. Попробуйте позже.",
  "サーバですべて削除されたことを確認できませんでした。ここでの同期は続きます。後でもう一度試してください。",
  "服务器未确认已全部删除。此处的同步会继续。请稍后重试。", "伺服器未確認已全部刪除。此處的同步會繼續。請稍後再試一次。")
new += arm('.Leftover', "Sync is off. Something of it couldn’t be removed from this Mac yet. Zonu tries again at its next start, and doesn’t use it.",
  "Sync ist aus. Etwas davon liess sich noch nicht von diesem Mac entfernen. Zonu versucht es beim nächsten Start wieder und benutzt es nicht.",
  "La synchronisation est désactivée. Un élément n’a pas encore pu être supprimé de ce Mac. Zonu ne l’utilise pas et réessaiera à sa prochaine ouverture.",
  "La sincronizzazione è disattivata. Qualcosa non è stato ancora rimosso da questo Mac. Zonu non lo usa e riproverà alla prossima apertura.",
  "La sincronización está desactivada. Algo aún no se ha podido eliminar de este Mac. Zonu no lo usa y volverá a intentarlo la próxima vez que se abra.",
  "Синхронизация выключена. Кое-что пока не удалось удалить с этого Mac. Zonu это не использует и попробует снова при следующем запуске.",
  "同期はオフです。一部のデータをまだこのMacから削除できていません。Zonuはそれを使わず、次に開いたときにもう一度削除します。",
  "同步已关闭。有些内容暂时无法从这台 Mac 移除。Zonu 不会使用它，并会在下次打开时重试。", "同步已關閉。有些內容暫時無法從這部 Mac 移除。Zonu 不會使用它，並會在下次開啟時再試一次。")
new += arm('.Stranded', "Sync is off here, but the server didn’t confirm that it deleted everything, and something couldn’t be removed from this Mac yet. To delete it on the server, join again with your number.",
  "Sync ist hier aus, aber der Server hat das Löschen nicht bestätigt, und etwas liess sich noch nicht von diesem Mac entfernen. Um es auf dem Server zu löschen, verbinde dich nochmals mit deiner Nummer.",
  "La synchronisation est désactivée ici, mais le serveur n’a pas confirmé la suppression, et un élément n’a pas encore pu être supprimé de ce Mac. Pour tout supprimer du serveur, reconnectez-vous avec votre numéro.",
  "Qui la sincronizzazione è disattivata, ma il server non ha confermato l’eliminazione e qualcosa non è stato ancora rimosso da questo Mac. Per eliminare tutto dal server, collegati di nuovo con il tuo numero.",
  "La sincronización está desactivada aquí, pero el servidor no ha confirmado la eliminación y algo aún no se ha podido eliminar de este Mac. Para eliminarlo todo del servidor, conéctate de nuevo con tu número.",
  "Здесь синхронизация выключена, но сервер не подтвердил удаление, и кое-что пока не удалось удалить с этого Mac. Чтобы удалить всё с сервера, снова подключитесь со своим номером.",
  "ここでは同期はオフですが、サーバですべて削除されたことを確認できず、一部のデータをまだこのMacから削除できていません。サーバから削除するには、番号を使ってもう一度接続してください。",
  "此处的同步已关闭，但服务器未确认已全部删除，而且有些内容暂时无法从这台 Mac 移除。若要从服务器删除，请使用你的号码重新加入。",
  "此處的同步已關閉，但伺服器未確認已全部刪除，而且有些內容暫時無法從這部 Mac 移除。若要從伺服器刪除，請使用你的號碼重新加入。")
new += arm('.Halfway', "Sync stands still, but Zonu couldn’t turn it off completely: your number is still on this Mac, and after a power failure sync could go on. Try again.",
  "Sync steht still, liess sich aber nicht ganz ausschalten: Deine Nummer ist noch auf diesem Mac, und nach einem Stromausfall könnte Sync weitermachen. Versuch es nochmals.",
  "La synchronisation est arrêtée, mais Zonu n’a pas pu la désactiver complètement\\u{a0}: votre numéro est encore sur ce Mac, et elle pourrait reprendre après une coupure de courant. Réessayez.",
  "La sincronizzazione è ferma, ma Zonu non è riuscito a disattivarla del tutto: il tuo numero è ancora su questo Mac e dopo un’interruzione di corrente potrebbe riprendere. Riprova.",
  "La sincronización está parada, pero Zonu no pudo desactivarla del todo: tu número sigue en este Mac y podría reanudarse tras un corte de luz. Inténtalo de nuevo.",
  "Синхронизация остановлена, но Zonu не удалось выключить её полностью: ваш номер ещё на этом Mac, и после сбоя питания она может возобновиться. Попробуйте снова.",
  "同期は止まっていますが、完全にはオフにできませんでした。番号がまだこのMacに残っていて、停電などの後に同期が再開することがあります。もう一度試してください。",
  "同步已停止，但 Zonu 未能将其完全关闭：你的号码仍在这台 Mac 上，断电后同步可能会继续。请重试。",
  "同步已停止，但 Zonu 未能將其完全關閉：你的號碼仍在這部 Mac 上，斷電後同步可能會繼續。請再試一次。")
new += arm('.NoDisk', "Zonu couldn’t write a file of sync, so nothing was turned on or joined. Check the disk, and try again.",
  "Zonu konnte eine Datei von Sync nicht schreiben. Darum wurde nichts eingeschaltet oder verbunden. Prüfe das Laufwerk, und versuch es nochmals.",
  "Zonu n’a pas pu écrire un fichier de synchronisation. Rien n’a donc été activé ni connecté. Vérifiez le disque et réessayez.",
  "Zonu non è riuscito a scrivere un file della sincronizzazione, quindi non è stato attivato né collegato nulla. Controlla il disco e riprova.",
  "Zonu no pudo escribir un archivo de sincronización, así que no se activó ni se conectó nada. Comprueba el disco e inténtalo de nuevo.",
  "Zonu не удалось записать файл синхронизации, поэтому ничего не включено и не подключено. Проверьте диск и попробуйте снова.",
  "同期のファイルを書き込めなかったため、同期のオンや接続は行われませんでした。ディスクを確認して、もう一度試してください。",
  "Zonu 无法写入同步文件，因此没有打开同步，也没有加入。请检查磁盘，然后重试。", "Zonu 無法寫入同步檔案，因此沒有開啟同步，也沒有加入。請檢查磁碟，然後再試一次。")
once('        .Unasked { status } =>', new + '        .Unasked { status } =>')
open(sys.argv[2],'w').write(t)
