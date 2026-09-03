import os
import json
import sqlite3
import time
import urllib.request
import urllib.parse
from datetime import datetime, timezone

TOKEN = os.environ.get("BOT_TOKEN")
if not TOKEN:
    raise RuntimeError("BOT_TOKEN is not set in Railway Variables")

API = f"https://api.telegram.org/bot{TOKEN}"
DB = "bot.db"

# Payment details
VISA_CARD = "4195 2500 4105 5540"
UZCARD_CARD = "5614 6824 0787 9776"
CARDHOLDER = "Azizjon Nazarov"

CONTACT = "https://t.me/jenezzys"
CHANNEL = "https://t.me/Aziznazarovsk"
TERMS_VERSION = "2026-09-03-v1"

# After you upload each free document to Telegram, put its Telegram file_id
# into Railway Variables as GIFT1_FILE_ID and GIFT2_FILE_ID.
GIFT1_FILE_ID = os.environ.get("GIFT1_FILE_ID", "").strip()
GIFT2_FILE_ID = os.environ.get("GIFT2_FILE_ID", "").strip()

RU = {
    "start": "Салом.\n\nВыбери язык:",
    "welcome": (
        "Тебя приветствует бот Aziz Nazarov.\n\n"
        "Здесь ты можешь узнать об обучении, наставничестве, "
        "получить бесплатные материалы и связаться со мной.\n\n"
        "Выбирай, с чего начнём 👇"
    ),
    "menu": "Главное меню 👇",
    "info": (
        "🧠 БАНКОВСКАЯ МАНИПУЛЯЦИЯ\n\n"
        "Моя система разбирает движение цены через цену, время, "
        "структуру и ликвидность.\n\n"
        "В обучении мы разбираем логику, по которой я читаю рынок, "
        "и переводим её в последовательную торговую систему.\n\n"
        "Это образовательный материал. Торговля на финансовых рынках "
        "связана с риском, а результат каждого трейдера индивидуален."
    ),
    "group": (
        "🎓 ГРУППОВОЙ ПОТОК 2.0\n\n"
        "Стоимость участия: $500.\n\n"
        "В программе — системное обучение торговому подходу: "
        "цена, время, структура, ликвидность, банковская манипуляция, "
        "входы и управление позицией.\n\n"
        "Формат: групповое обучение.\n"
        "Занятие: 1 раз в неделю.\n\n"
        "Перед оплатой необходимо ознакомиться и согласиться "
        "с условиями участия."
    ),
    "individual": (
        "👤 ИНДИВИДУАЛЬНОЕ НАСТАВНИЧЕСТВО\n\n"
        "Стоимость: $3,000.\n\n"
        "Индивидуальное обучение банковской манипуляции с нуля "
        "с персональным разбором торговли, ошибок и построением "
        "системы под трейдера.\n\n"
        "Занятие: 1 раз в неделю.\n\n"
        "Перед оплатой необходимо ознакомиться и согласиться "
        "с условиями участия."
    ),
    "payment_group": (
        "💳 ОПЛАТА — ГРУППОВОЙ ПОТОК 2.0\n\n"
        "Сумма: $500\n\n"
        "💳 VISA\n"
        f"{VISA_CARD}\n"
        f"Получатель: {CARDHOLDER}\n\n"
        "💳 UZCARD\n"
        f"{UZCARD_CARD}\n"
        f"Получатель: {CARDHOLDER}\n\n"
        "После перевода нажми кнопку ниже и отправь чек/скриншот "
        "оплаты в личный Telegram."
    ),
    "payment_individual": (
        "💳 ОПЛАТА — ИНДИВИДУАЛЬНОЕ НАСТАВНИЧЕСТВО\n\n"
        "Сумма: $3,000\n\n"
        "💳 VISA\n"
        f"{VISA_CARD}\n"
        f"Получатель: {CARDHOLDER}\n\n"
        "💳 UZCARD\n"
        f"{UZCARD_CARD}\n"
        f"Получатель: {CARDHOLDER}\n\n"
        "После перевода нажми кнопку ниже и отправь чек/скриншот "
        "оплаты в личный Telegram."
    ),
    "material": (
        "🎁 БЕСПЛАТНЫЕ МАТЕРИАЛЫ\n\n"
        "Здесь ты можешь получить два бесплатных материала "
        "по техническому анализу и чтению рынка.\n\n"
        "Выбирай часть или забирай обе 👇"
    ),
    "material_unavailable": (
        "Материал пока не подключён к боту.\n\n"
        "После загрузки файла в Telegram и добавления его file_id "
        "в Railway он станет доступен здесь."
    ),
    "faq": "❓ ЧАСТЫЕ ВОПРОСЫ\n\nВыбери вопрос:",
    "faq_included": (
        "Что входит в обучение?\n\n"
        "Видеоматериалы, файлы, обучение торговому подходу и "
        "личное наставничество в зависимости от выбранного формата."
    ),
    "faq_experience": (
        "Нужен ли опыт?\n\n"
        "Желательно иметь базовое понимание торговли, платформ "
        "и брокеров. Без опыта освоение материала может потребовать "
        "больше времени."
    ),
    "faq_difference": (
        "Чем отличается группа от индивидуального наставничества?\n\n"
        "В группе обучение проходит вместе с другими участниками. "
        "В индивидуальном формате работа строится один на один "
        "с персональным вниманием."
    ),
    "faq_schedule": (
        "Как проходит обучение?\n\n"
        "И в групповом, и в индивидуальном формате — одно занятие "
        "в неделю."
    ),
    "faq_payment": (
        "Как проходит оплата?\n\n"
        "Оплата производится переводом на одну из указанных карт "
        "после ознакомления и принятия условий."
    ),
    "faq_after": (
        "Что происходит после оплаты?\n\n"
        "После подтверждения оплаты с тобой связываются в Telegram "
        "и предоставляют дальнейшие инструкции по участию."
    ),
    "faq_refund": (
        "Есть ли возврат?\n\n"
        "Условия возврата определяются условиями участия и "
        "применимым законодательством. Обязательные права потребителя, "
        "если они применимы, имеют приоритет."
    ),
    "faq_profit": (
        "Гарантируется ли прибыль?\n\n"
        "Нет. Обучение является образовательной услугой и не "
        "гарантирует прибыль или конкретный финансовый результат. "
        "Торговля связана с риском."
    ),
    "agreement": (
        "📜 УСЛОВИЯ УЧАСТИЯ\n\n"
        "Перед покупкой внимательно ознакомься с условиями.\n\n"
        "1. Характер услуги\n"
        "Обучение и наставничество являются образовательными услугами. "
        "Материалы предназначены для обучения торговому подходу и "
        "не являются индивидуальной инвестиционной рекомендацией.\n\n"
        "2. Ответственность участника\n"
        "Участник самостоятельно принимает торговые решения, выполняет "
        "задания и отвечает за результаты своей торговли.\n\n"
        "3. Риск\n"
        "Торговля финансовыми инструментами связана с риском потери "
        "денежных средств. Прибыль и конкретный результат не гарантируются.\n\n"
        "4. Дисциплина\n"
        "Участник обязан выполнять задания и демонстрировать прогресс. "
        "При систематическом невыполнении заданий предусмотрены "
        "3 предупреждения. После третьего предупреждения участие "
        "в группе может быть прекращено в соответствии с условиями "
        "участия.\n\n"
        "5. Материалы\n"
        "Запрещается передавать, продавать, публиковать или "
        "распространять учебные материалы, ссылки и записи обучения "
        "третьим лицам без разрешения.\n\n"
        "6. Оплата и возврат\n"
        "После оплаты возврат денежных средств не производится, "
        "за исключением случаев, когда иной порядок возврата "
        "обязательно предусмотрен применимым законодательством.\n\n"
        "7. Осознанное согласие\n"
        "Нажимая «✅ Я принимаю условия», ты подтверждаешь, что "
        "прочитал условия, понял их и сознательно принимаешь их "
        "для выбранного формата обучения.\n\n"
        "Факт согласия фиксируется ботом вместе с Telegram ID, "
        "username, датой и версией условий."
    ),
    "accepted": "✅ Условия приняты.\n\nТеперь можно перейти к выбранному формату обучения.",
    "declined": "❌ Без принятия условий перейти к оплате невозможно.\n\nТы можешь вернуться в главное меню.",
    "contact": "📩 СВЯЗАТЬСЯ СО МНОЙ\n\nПо вопросам обучения и оплаты:\n@jenezzys",
}

UZ = {
    "start": "Salom.\n\nTilni tanlang:",
    "welcome": (
        "Aziz Nazarov botiga xush kelibsiz.\n\n"
        "Bu yerda ta’lim, mentorlik, bepul materiallar haqida "
        "ma’lumot olishingiz va men bilan bog‘lanishingiz mumkin.\n\n"
        "Qayerdan boshlaymiz? 👇"
    ),
    "menu": "Asosiy menyu 👇",
    "info": (
        "🧠 BANK MANIPULYATSIYASI\n\n"
        "Mening tizimim narx, vaqt, struktura va likvidlik orqali "
        "narx harakatini tahlil qiladi.\n\n"
        "Ta’lim davomida men bozorni qanday o‘qishimni va bu "
        "mantiqni yagona savdo tizimiga qanday birlashtirishni ko‘rib chiqamiz.\n\n"
        "Bu ta’limiy material. Moliyaviy bozorlarda savdo qilish "
        "risk bilan bog‘liq va har bir treyderning natijasi individual."
    ),
    "group": (
        "🎓 GURUHLI OQIM 2.0\n\n"
        "Ishtirok narxi: $500.\n\n"
        "Dastur: narx, vaqt, struktura, likvidlik, bank manipulyatsiyasi, "
        "kirishlar va pozitsiyani boshqarish bo‘yicha tizimli ta’lim.\n\n"
        "Format: guruhli ta’lim.\n"
        "Dars: haftasiga 1 marta.\n\n"
        "To‘lovdan oldin shartlar bilan tanishib, rozilik berish kerak."
    ),
    "individual": (
        "👤 INDIVIDUAL MENTORLIK\n\n"
        "Narxi: $3,000.\n\n"
        "Bank manipulyatsiyasini noldan individual o‘rganish, "
        "savdo, xatolar va treyder uchun tizimni shaxsiy tahlil qilish.\n\n"
        "Dars: haftasiga 1 marta.\n\n"
        "To‘lovdan oldin shartlar bilan tanishib, rozilik berish kerak."
    ),
    "payment_group": (
        "💳 TO‘LOV — GURUHLI OQIM 2.0\n\n"
        "Summa: $500\n\n"
        "💳 VISA\n"
        f"{VISA_CARD}\n"
        f"Qabul qiluvchi: {CARDHOLDER}\n\n"
        "💳 UZCARD\n"
        f"{UZCARD_CARD}\n"
        f"Qabul qiluvchi: {CARDHOLDER}\n\n"
        "To‘lovdan so‘ng quyidagi tugmani bosing va chek/skrinshotni "
        "Telegram orqali yuboring."
    ),
    "payment_individual": (
        "💳 TO‘LOV — INDIVIDUAL MENTORLIK\n\n"
        "Summa: $3,000\n\n"
        "💳 VISA\n"
        f"{VISA_CARD}\n"
        f"Qabul qiluvchi: {CARDHOLDER}\n\n"
        "💳 UZCARD\n"
        f"{UZCARD_CARD}\n"
        f"Qabul qiluvchi: {CARDHOLDER}\n\n"
        "To‘lovdan so‘ng quyidagi tugmani bosing va chek/skrinshotni "
        "Telegram orqali yuboring."
    ),
    "material": (
        "🎁 BEPUL MATERIALLAR\n\n"
        "Bu yerda texnik tahlil va bozorni o‘qish bo‘yicha "
        "ikki bepul materialni olishingiz mumkin.\n\n"
        "Bir qismini yoki ikkalasini tanlang 👇"
    ),
    "material_unavailable": (
        "Material hali botga ulanmagan.\n\n"
        "Fayl Telegramga yuklanib, uning file_id qiymati "
        "Railway Variables orqali ulanganidan keyin mavjud bo‘ladi."
    ),
    "faq": "❓ KO‘P BERILADIGAN SAVOLLAR\n\nSavolni tanlang:",
    "faq_included": (
        "Ta’limga nimalar kiradi?\n\n"
        "Video materiallar, fayllar, savdo yondashuvi bo‘yicha ta’lim "
        "va tanlangan formatga qarab shaxsiy mentorlik."
    ),
    "faq_experience": (
        "Tajriba kerakmi?\n\n"
        "Savdo, platformalar va brokerlar haqida boshlang‘ich tushunchaga "
        "ega bo‘lish ma’qul. Tajribasiz o‘zlashtirish ko‘proq vaqt talab qilishi mumkin."
    ),
    "faq_difference": (
        "Guruh va individual mentorlik farqi nima?\n\n"
        "Guruhda boshqa ishtirokchilar bilan birga o‘qiladi. "
        "Individual formatda esa ish bir kishiga va shaxsiy e’tiborga qaratiladi."
    ),
    "faq_schedule": "Ta’lim qanday o‘tadi?\n\nGuruhli va individual formatda — haftasiga bir marta dars.",
    "faq_payment": "To‘lov qanday amalga oshiriladi?\n\nShartlar bilan tanishib, rozilik bergandan so‘ng ko‘rsatilgan kartalardan biriga o‘tkazma qilinadi.",
    "faq_after": "To‘lovdan keyin nima bo‘ladi?\n\nTo‘lov tasdiqlangach, Telegram orqali bog‘lanib, keyingi ishtirok bo‘yicha ko‘rsatmalar beriladi.",
    "faq_refund": "Qaytarish bormi?\n\nQaytarish shartlari ishtirok shartlari va amaldagi qonunchilik bilan belgilanadi. Majburiy iste’molchi huquqlari, agar qo‘llansa, ustun hisoblanadi.",
    "faq_profit": "Foyda kafolatlanadimi?\n\nYo‘q. Ta’lim foyda yoki aniq moliyaviy natijani kafolatlamaydi. Savdo risk bilan bog‘liq.",
    "agreement": (
        "📜 ISHTIROK SHARTLARI\n\n"
        "Xarid qilishdan oldin shartlarni diqqat bilan o‘qing.\n\n"
        "1. Xizmat turi\n"
        "Ta’lim va mentorlik ta’limiy xizmat hisoblanadi. Materiallar "
        "savdo yondashuvini o‘rganish uchun mo‘ljallangan va individual "
        "investitsiya tavsiyasi hisoblanmaydi.\n\n"
        "2. Ishtirokchining javobgarligi\n"
        "Ishtirokchi savdo qarorlarini mustaqil qabul qiladi, topshiriqlarni "
        "bajaradi va o‘z savdo natijalari uchun javob beradi.\n\n"
        "3. Risk\n"
        "Moliyaviy instrumentlar bilan savdo mablag‘ yo‘qotish xavfini "
        "o‘z ichiga oladi. Foyda yoki aniq natija kafolatlanmaydi.\n\n"
        "4. Intizom\n"
        "Ishtirokchi topshiriqlarni bajarishi va rivojlanishini ko‘rsatishi "
        "kerak. Tizimli ravishda topshiriqlar bajarilmasa, 3 ta ogohlantirish "
        "beriladi. Uchinchi ogohlantirishdan so‘ng guruhdagi ishtirok "
        "ishtirok shartlariga muvofiq tugatilishi mumkin.\n\n"
        "5. Materiallar\n"
        "O‘quv materiallari, havolalar va yozuvlarni ruxsatsiz uchinchi "
        "shaxslarga berish, sotish, tarqatish yoki ommaga joylashtirish taqiqlanadi.\n\n"
        "6. To‘lov va qaytarish\n"
        "To‘lovdan keyin pul mablag‘lari qaytarilmaydi, bundan amaldagi "
        "qonunchilik bo‘yicha majburiy qaytarish holatlari mustasno.\n\n"
        "7. Ongli rozilik\n"
        "«✅ Shartlarni qabul qilaman» tugmasini bosish orqali siz shartlarni "
        "o‘qiganingizni, tushunganingizni va tanlangan ta’lim formatiga ongli "
        "ravishda rozilik bildirganingizni tasdiqlaysiz.\n\n"
        "Rozilik Telegram ID, username, sana va shartlar versiyasi bilan botda qayd etiladi."
    ),
    "accepted": "✅ Shartlar qabul qilindi.\n\nEndi tanlangan ta’lim formatiga o‘tishingiz mumkin.",
    "declined": "❌ Shartlar qabul qilinmasa, to‘lovga o‘tib bo‘lmaydi.\n\nAsosiy menyuga qaytishingiz mumkin.",
    "contact": "📩 MEN BILAN BOG‘LANISH\n\nTa’lim va to‘lov bo‘yicha:\n@jenezzys",
}


def db():
    return sqlite3.connect(DB)


def init_db():
    c = db()
    c.execute("""
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY,
            username TEXT,
            lang TEXT DEFAULT 'ru',
            terms_version TEXT DEFAULT '',
            terms_accepted_at TEXT DEFAULT ''
        )
    """)
    cols = {row[1] for row in c.execute("PRAGMA table_info(users)").fetchall()}
    if "terms_version" not in cols:
        c.execute("ALTER TABLE users ADD COLUMN terms_version TEXT DEFAULT ''")
    if "terms_accepted_at" not in cols:
        c.execute("ALTER TABLE users ADD COLUMN terms_accepted_at TEXT DEFAULT ''")
    c.commit()
    c.close()


def save_user(uid, username, lang=None):
    c = db()
    row = c.execute("SELECT lang FROM users WHERE id=?", (uid,)).fetchone()
    current = row[0] if row else "ru"
    chosen = lang or current or "ru"
    c.execute("""
        INSERT INTO users(id, username, lang)
        VALUES(?,?,?)
        ON CONFLICT(id) DO UPDATE SET
            username=excluded.username,
            lang=excluded.lang
    """, (uid, username or "", chosen))
    c.commit()
    c.close()


def get_lang(uid):
    c = db()
    row = c.execute("SELECT lang FROM users WHERE id=?", (uid,)).fetchone()
    c.close()
    return row[0] if row and row[0] in ("ru", "uz") else "ru"


def terms_accepted(uid):
    c = db()
    row = c.execute("SELECT terms_version FROM users WHERE id=?", (uid,)).fetchone()
    c.close()
    return bool(row and row[0] == TERMS_VERSION)


def accept_terms(uid, username):
    now = datetime.now(timezone.utc).isoformat()
    c = db()
    c.execute("""
        UPDATE users
        SET username=?, terms_version=?, terms_accepted_at=?
        WHERE id=?
    """, (username or "", TERMS_VERSION, now, uid))
    c.commit()
    c.close()


def api(method, data=None):
    body = urllib.parse.urlencode(data or {}).encode()
    req = urllib.request.Request(f"{API}/{method}", data=body)
    with urllib.request.urlopen(req, timeout=65) as r:
        return json.loads(r.read().decode())


def keyboard(rows):
    return json.dumps(
        {"inline_keyboard": [
            [{"text": t, "callback_data": d} for t, d in row] for row in rows
        ]},
        ensure_ascii=False
    )


def url_keyboard(rows):
    return json.dumps(
        {"inline_keyboard": [
            [
                {"text": t, "url": url} if url
                else {"text": t, "callback_data": callback}
                for t, url, callback in row
            ] for row in rows
        ]},
        ensure_ascii=False
    )


def send(chat_id, text, kb=None):
    data = {"chat_id": chat_id, "text": text}
    if kb:
        data["reply_markup"] = kb
    return api("sendMessage", data)


def send_document(chat_id, file_id, caption=None):
    data = {"chat_id": chat_id, "document": file_id}
    if caption:
        data["caption"] = caption
    return api("sendDocument", data)


def edit(chat_id, message_id, text, kb=None):
    data = {"chat_id": chat_id, "message_id": message_id, "text": text}
    if kb:
        data["reply_markup"] = kb
    return api("editMessageText", data)


def answer(qid):
    try:
        api("answerCallbackQuery", {"callback_query_id": qid})
    except Exception:
        pass


def language_keyboard():
    return keyboard([[("🇷🇺 Русский", "lang_ru"), ("🇺🇿 O‘zbekcha", "lang_uz")]])


def menu_keyboard(lang):
    if lang == "uz":
        rows = [
            [("🎓 Guruhli oqim 2.0 — $500", "group")],
            [("👤 Individual mentorlik — $3,000", "individual")],
            [("🎁 Bepul material", "material")],
            [("📢 Telegram kanal", "channel")],
            [("❓ Ko‘p beriladigan savollar", "faq")],
            [("📩 Men bilan bog‘lanish", "contact")],
            [("🌐 Tilni o‘zgartirish", "language")],
        ]
    else:
        rows = [
            [("🎓 Групповой поток 2.0 — $500", "group")],
            [("👤 Индивидуальное наставничество — $3,000", "individual")],
            [("🎁 Бесплатный материал", "material")],
            [("📢 Telegram-канал", "channel")],
            [("❓ Частые вопросы", "faq")],
            [("📩 Связаться со мной", "contact")],
            [("🌐 Изменить язык", "language")],
        ]
    return keyboard(rows)


def back_keyboard(lang):
    return keyboard([
        [("← Orqaga", "back")] if lang == "uz" else [("← Назад", "back")]
    ])


def course_keyboard(lang, course):
    if lang == "uz":
        return keyboard([
            [("📜 Shartlarni ko‘rish", f"terms_{course}")],
            [("← Orqaga", "back")],
        ])
    return keyboard([
        [("📜 Ознакомиться с условиями", f"terms_{course}")],
        [("← Назад", "back")],
    ])


def terms_keyboard(lang, course):
    if lang == "uz":
        return keyboard([
            [("✅ Shartlarni qabul qilaman", f"accept_{course}")],
            [("❌ Qabul qilmayman", "decline_terms")],
            [("← Orqaga", "back")],
        ])
    return keyboard([
        [("✅ Я принимаю условия", f"accept_{course}")],
        [("❌ Не принимаю", "decline_terms")],
        [("← Назад", "back")],
    ])


def payment_keyboard(lang):
    if lang == "uz":
        return url_keyboard([
            [("✅ To‘lovni tasdiqlash", CONTACT, None)],
            [("← Orqaga", None, "back")],
        ])
    return url_keyboard([
        [("✅ Подтвердить оплату", CONTACT, None)],
        [("← Назад", None, "back")],
    ])


def material_keyboard(lang):
    if lang == "uz":
        return keyboard([
            [("📕 1-qism", "gift1")],
            [("📗 2-qism", "gift2")],
            [("📚 Ikkalasini olish", "gift_both")],
            [("← Orqaga", "back")],
        ])
    return keyboard([
        [("📕 Получить часть 1", "gift1")],
        [("📗 Получить часть 2", "gift2")],
        [("📚 Получить обе части", "gift_both")],
        [("← Назад", "back")],
    ])


def faq_keyboard(lang):
    keys = [
        ("📚 Nimalar kiradi?", "faq_included"),
        ("🎯 Tajriba kerakmi?", "faq_experience"),
        ("⚖️ Guruh va individual farqi", "faq_difference"),
        ("🗓 Qanday o‘tadi?", "faq_schedule"),
        ("💳 To‘lov qanday?", "faq_payment"),
        ("➡️ To‘lovdan keyin nima?", "faq_after"),
        ("↩️ Qaytarish bormi?", "faq_refund"),
        ("📈 Foyda kafolatlanadimi?", "faq_profit"),
    ]
    if lang == "uz":
        return keyboard([[x] for x in keys] + [[("← Orqaga", "back")]])
    ru = [
        ("📚 Что входит?", "faq_included"),
        ("🎯 Нужен ли опыт?", "faq_experience"),
        ("⚖️ Группа или индивидуально?", "faq_difference"),
        ("🗓 Как проходит обучение?", "faq_schedule"),
        ("💳 Как проходит оплата?", "faq_payment"),
        ("➡️ Что после оплаты?", "faq_after"),
        ("↩️ Есть ли возврат?", "faq_refund"),
        ("📈 Гарантируется ли прибыль?", "faq_profit"),
    ]
    return keyboard([[x] for x in ru] + [[("← Назад", "back")]])


def show_menu(chat, uid, mid=None):
    lang = get_lang(uid)
    texts = UZ if lang == "uz" else RU
    if mid:
        edit(chat, mid, texts["menu"], menu_keyboard(lang))
    else:
        send(chat, texts["menu"], menu_keyboard(lang))


def show_course(chat, uid, course, mid=None):
    lang = get_lang(uid)
    texts = UZ if lang == "uz" else RU
    if mid:
        edit(chat, mid, texts[course], course_keyboard(lang, course))
    else:
        send(chat, texts[course], course_keyboard(lang, course))


def show_terms(chat, uid, course, mid=None):
    lang = get_lang(uid)
    texts = UZ if lang == "uz" else RU
    if mid:
        edit(chat, mid, texts["agreement"], terms_keyboard(lang, course))
    else:
        send(chat, texts["agreement"], terms_keyboard(lang, course))


def show_payment(chat, uid, course, mid=None):
    lang = get_lang(uid)
    texts = UZ if lang == "uz" else RU
    key = "payment_group" if course == "group" else "payment_individual"
    if mid:
        edit(chat, mid, texts[key], payment_keyboard(lang))
    else:
        send(chat, texts[key], payment_keyboard(lang))


def send_gift(chat, uid, number):
    lang = get_lang(uid)
    file_id = GIFT1_FILE_ID if number == 1 else GIFT2_FILE_ID
    if not file_id:
        send(chat, (UZ if lang == "uz" else RU)["material_unavailable"],
             back_keyboard(lang))
        return
    if lang == "uz":
        caption = "📕 Bepul material — 1-qism" if number == 1 else "📗 Bepul material — 2-qism"
    else:
        caption = "📕 Бесплатный материал — часть 1" if number == 1 else "📗 Бесплатный материал — часть 2"
    send_document(chat, file_id, caption)


def handle_message(m):
    chat = m["chat"]["id"]
    uid = m["from"]["id"]
    save_user(uid, m["from"].get("username", ""))

    if m.get("text") == "/start":
        send(chat, RU["start"], language_keyboard())
        return

    lang = get_lang(uid)
    texts = UZ if lang == "uz" else RU
    send(chat, texts["welcome"], menu_keyboard(lang))


def handle_callback(q):
    uid = q["from"]["id"]
    username = q["from"].get("username", "")
    chat = q["message"]["chat"]["id"]
    mid = q["message"]["message_id"]
    data = q["data"]

    save_user(uid, username)

    if data.startswith("lang_"):
        lang = data[-2:]
        save_user(uid, username, lang)
        texts = UZ if lang == "uz" else RU
        edit(chat, mid, texts["welcome"], menu_keyboard(lang))
        answer(q["id"])
        return

    lang = get_lang(uid)
    texts = UZ if lang == "uz" else RU

    if data == "back":
        show_menu(chat, uid, mid)

    elif data == "language":
        edit(chat, mid, texts["start"], language_keyboard())

    elif data == "info":
        edit(chat, mid, texts["info"], back_keyboard(lang))

    elif data == "group":
        show_course(chat, uid, "group", mid)

    elif data == "individual":
        show_course(chat, uid, "individual", mid)

    elif data == "terms_group":
        show_terms(chat, uid, "group", mid)

    elif data == "terms_individual":
        show_terms(chat, uid, "individual", mid)

    elif data == "accept_group":
        accept_terms(uid, username)
        edit(chat, mid, texts["accepted"], keyboard([
            [("💳 Перейти к оплате", "pay_group")] if lang == "ru"
            else [("💳 To‘lovga o‘tish", "pay_group")],
            [("← Назад", "back")] if lang == "ru"
            else [("← Orqaga", "back")],
        ]))

    elif data == "accept_individual":
        accept_terms(uid, username)
        edit(chat, mid, texts["accepted"], keyboard([
            [("💳 Перейти к оплате", "pay_individual")] if lang == "ru"
            else [("💳 To‘lovga o‘tish", "pay_individual")],
            [("← Назад", "back")] if lang == "ru"
            else [("← Orqaga", "back")],
        ]))

    elif data == "decline_terms":
        edit(chat, mid, texts["declined"], back_keyboard(lang))

    elif data == "pay_group":
        if terms_accepted(uid):
            show_payment(chat, uid, "group", mid)
        else:
            show_terms(chat, uid, "group", mid)

    elif data == "pay_individual":
        if terms_accepted(uid):
            show_payment(chat, uid, "individual", mid)
        else:
            show_terms(chat, uid, "individual", mid)

    elif data == "material":
        edit(chat, mid, texts["material"], material_keyboard(lang))

    elif data == "gift1":
        send_gift(chat, uid, 1)

    elif data == "gift2":
        send_gift(chat, uid, 2)

    elif data == "gift_both":
        if GIFT1_FILE_ID:
            send_gift(chat, uid, 1)
        if GIFT2_FILE_ID:
            send_gift(chat, uid, 2)
        if not GIFT1_FILE_ID and not GIFT2_FILE_ID:
            send(chat, texts["material_unavailable"], back_keyboard(lang))

    elif data == "channel":
        text = (
            "📢 Telegram-канал\n\nПереходи в канал:"
            if lang == "ru"
            else "📢 Telegram kanal\n\nKanalga o‘tish:"
        )
        button = "📢 Открыть канал" if lang == "ru" else "📢 Kanalni ochish"
        back = "← Назад" if lang == "ru" else "← Orqaga"
        edit(chat, mid, text, url_keyboard([
            [(button, CHANNEL, None)],
            [(back, None, "back")],
        ]))

    elif data == "contact":
        button = "💬 Написать мне" if lang == "ru" else "💬 Menga yozish"
        back = "← Назад" if lang == "ru" else "← Orqaga"
        edit(chat, mid, texts["contact"], url_keyboard([
            [(button, CONTACT, None)],
            [(back, None, "back")],
        ]))

    elif data == "faq":
        edit(chat, mid, texts["faq"], faq_keyboard(lang))

    elif data.startswith("faq_") and data in texts:
        back_q = "← К вопросам" if lang == "ru" else "← Savollarga"
        back_m = "← Назад" if lang == "ru" else "← Orqaga"
        edit(chat, mid, texts[data], keyboard([
            [(back_q, "faq")],
            [(back_m, "back")],
        ]))

    answer(q["id"])


def main():
    init_db()
    offset = 0
    print("Aziz Nazarov bot started")

    while True:
        try:
            result = api("getUpdates", {
                "offset": offset,
                "timeout": 50,
                "allowed_updates": json.dumps(["message", "callback_query"]),
            })
            for update in result.get("result", []):
                offset = update["update_id"] + 1
                if "message" in update:
                    handle_message(update["message"])
                elif "callback_query" in update:
                    handle_callback(update["callback_query"])
        except Exception as e:
            print("Error:", repr(e))
            time.sleep(3)


if __name__ == "__main__":
    main()
