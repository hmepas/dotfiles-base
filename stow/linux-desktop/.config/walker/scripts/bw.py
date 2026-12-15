#!/usr/bin/env python3
"""Walker/Elephant Bitwarden actions. Only `list` writes to the launcher."""

import json
import subprocess as sp
import sys
import time
from urllib.parse import urlsplit
from uuid import UUID

CLIPBOARD_SECONDS = 20
TOTP = object()  # request the current code only after selection, never copy the seed


def run(*args, **kwargs):
    return sp.run(args, stdout=sp.PIPE, stderr=sp.DEVNULL, check=True, **kwargs).stdout


def fail(message):
    sp.run(["notify-send", "Bitwarden", message], stderr=sp.DEVNULL)
    raise SystemExit(1)


def hostname(uri):
    try:
        return urlsplit(uri if "://" in uri else "//" + uri).hostname or ""
    except ValueError:
        return ""


def target_window():
    # Walker is a layer surface, not a regular client. Record the last focused
    # window while searching, before any pinentry or delayed action can run.
    try:
        clients = json.loads(run("hyprctl", "-j", "clients"))
        return next((c["address"] for c in clients if c["focusHistoryID"] == 0), "")
    except (OSError, sp.CalledProcessError, ValueError, KeyError):
        return ""  # copying still works, typing must fail closed


def entries():
    target = target_window()
    # rbw 1.15 list --raw returns metadata, not passwords/notes. Discard
    # everything except login labels, hostnames and the opaque selection ID.
    rows = []
    for item in json.loads(run("rbw", "list", "--raw")):
        if item["type"] != "Login":
            continue
        name = item["name"] or "(без имени)"
        user, folder = item["user"] or "", item["folder"] or ""
        hosts = [hostname(uri) for uri in item["uris"] or []]
        detail = " · ".join(filter(None, (user, folder)))
        rows.append({
            "Text": name, "Subtext": detail,
            "Keywords": [folder, *hosts, f"{name} {user} {folder}"],
            "Value": f"{item['id']} {target}",
        })
    return rows


def choose_field(item):
    data = item["data"]
    fields = [("Пароль", data.get("password")), ("Логин", data.get("username"))]
    if data.get("totp"):
        fields.append(("Код 2FA", TOTP))
    for i, uri in enumerate(data.get("uris") or [], 1):
        fields.append((f"URL {i} · {hostname(uri['uri'])}", uri["uri"]))
    for i, field in enumerate(item["fields"], 1):
        fields.append((f"Поле {i} · {field['name'] or 'без имени'}", field["value"]))
    fields.append(("Заметки", item.get("notes")))
    fields = [(k, v) for k, v in fields if v]
    if not fields:
        fail("У записи нет заполненных полей")

    # A numeric index also distinguishes custom fields with identical names.
    labels = "\n".join(" ".join(k.split()) for k, _ in fields)
    choice = sp.run(
        ["walker", "--dmenu", "--index", "--placeholder", "Bitwarden · скопировать поле"],
        input=labels.encode(), stdout=sp.PIPE, stderr=sp.DEVNULL,
    )
    if choice.returncode or not choice.stdout.strip().isdigit():
        raise SystemExit(0)  # Escape
    run("rbw", "unlocked")  # the vault may have locked while the card was open
    return fields[int(choice.stdout)][1]


def read_value(action, uid):
    run("rbw", "unlocked")
    if action != "totp":
        item = json.loads(run("rbw", "get", "--raw", uid))
        if item["id"] != uid:
            fail("Запись больше недоступна")
        if action == "fields":
            value = choose_field(item)
        else:
            key = {"type": "password", "password": "password", "username": "username"}[action]
            value = item["data"].get(key)
        if value is not TOTP:
            return value
    try:
        return run("rbw", "code", uid).decode().strip()
    except sp.CalledProcessError:
        fail("Не удалось получить код 2FA для этой записи")


def copy(value):
    # End only our own clipboard owner. A delayed wl-copy --clear would also
    # erase anything the user copied afterwards. Never put secrets in argv.
    try:
        run(
            "wl-copy", "--foreground", "--sensitive", "--type", "text/plain;charset=utf-8",
            input=value.encode(), timeout=CLIPBOARD_SECONDS,
        )
    except sp.TimeoutExpired:
        pass


def type_password(value, target, started):
    # Wait for the layer to close. Do not send control keys, switch windows,
    # or type after a slow unlock/re-prompt. This cannot verify a web origin.
    if not value.isprintable():
        fail("В пароле есть управляющие символы. Используйте копирование.")
    time.sleep(0.25)
    layers = json.loads(run("hyprctl", "-j", "layers"))
    if any(monitor["levels"].get("3") for monitor in layers.values()):
        fail("Поверх окна есть оверлей. Пароль не введён.")
    active = json.loads(run("hyprctl", "-j", "activewindow"))
    if not target or target != active.get("address") or time.monotonic() - started > 2:
        fail("Окно изменилось или ввод задержался. Пароль не введён.")
    run("wtype", "-", input=value.encode())


def main(action):
    if action == "list":
        print(json.dumps(entries(), ensure_ascii=False))
        return
    if action in ("unlock", "sync"):
        title = "Bitwarden · поиск"
        if action == "sync":
            result = sp.run(["rbw", "sync"], stdout=sp.DEVNULL, stderr=sp.PIPE)
            if result.returncode:
                if b"missing field `access_token`" in result.stderr:
                    fail("Сессия rbw не обновилась. Повторный вход: dotfiles-base/docs/rbw.md")
                fail("Хранилище не обновлено. Проверьте rbw sync в терминале.")
            title = "Bitwarden · синхронизация прошла"
        else:
            run("rbw", "unlock")
        run("walker", "--provider", "menus:bw", "--placeholder", title)
        return
    if action == "lock":
        run("rbw", "lock")
        return

    started = time.monotonic()
    uid, _, target = sys.stdin.read().strip().partition(" ")
    value = read_value(action, str(UUID(uid)))
    if not value:
        fail("Поле не заполнено")
    if action == "type":
        type_password(value, target, started)
    else:
        copy(value)


if __name__ == "__main__":
    try:
        main(sys.argv[1])
    except (OSError, sp.CalledProcessError, ValueError, KeyError, TypeError, IndexError):
        # Never forward rbw output or vault data into notifications / journal.
        if sys.argv[1:] == ["list"]:
            raise SystemExit(1)  # Walker shows a retry action, not one notification per key
        fail("Не удалось выполнить действие. Проверьте rbw unlock и rbw sync в терминале.")
