from dataclasses import dataclass


@dataclass(frozen=True)
class Rule:
    role: str
    group: str
    priority: int
    cooldown_days: int = 3
    max_impressions: int = 1
    threshold_days: int = 0
    enabled: bool = True
    push_enabled: bool = False
    threshold_count: int = 0


RULES = {
    "agency_checkin": Rule("agency_owner", "operational", 100, max_impressions=2, threshold_days=1, push_enabled=True),
    "agency_pro_expiry": Rule("agency_owner", "operational", 95, threshold_days=3, push_enabled=True),
    "traveler_ticket": Rule("traveler", "feature", 90, push_enabled=True),
    "agency_memories": Rule("agency_owner", "operational", 80, max_impressions=2, threshold_days=1, push_enabled=True),
    "traveler_memories": Rule("traveler", "operational", 70),
    "agency_verification": Rule("agency_owner", "feature", 60, cooldown_days=14, max_impressions=2),
    "agency_forms": Rule("agency_owner", "feature", 45),
    "agency_sharing": Rule("agency_owner", "feature", 35),
    "traveler_companions": Rule("traveler", "feature", 25, threshold_days=60, threshold_count=2),
    "traveler_discover": Rule("traveler", "discovery", 15, cooldown_days=30, threshold_days=50, push_enabled=True),
    # Kept off until concrete Pro benefits are ready to promote.
    "agency_pro": Rule("agency_owner", "offer", 5, cooldown_days=14, max_impressions=3, threshold_days=10, enabled=False),
    "guest_signup": Rule("guest", "feature", 20, cooldown_days=14, max_impressions=2, threshold_days=0, threshold_count=5),
}

PUSH_CAMPAIGNS = frozenset({"agency_checkin", "agency_memories", "traveler_ticket", "traveler_discover", "agency_pro_expiry"})

# Reviewed copy; the dashboard controls rules, never arbitrary HTML or deep links.
COPY = {
    "en": {
        "agency_pro_expiry": ("Your Safra Pro plan ends soon", "Your current Pro period is nearing its end. Review your expiry date and renew from your billing page to keep Pro active.", "Renew Pro"),
        "agency_checkin": ("Ready for departure?", "Use Safra to scan each traveler’s QR ticket and keep track of who has arrived. You decide when to open check-in.", "Go to check-in"),
        "traveler_ticket": ("Your ticket is ready", "Your confirmed reservation includes a QR ticket for each participant. Open yours and save it before you travel.", "View my ticket"),
        "agency_memories": ("Give the trip a lasting memory", "Your trip has ended. Add your photos to a Google Drive folder, then share the link with your travelers.", "Share memories"),
        "traveler_memories": ("A little trip down memory lane", "Your agency has shared photos from your trip. Take a look at the memories waiting for you.", "View memories"),
        "agency_verification": ("Help travelers get to know your agency", "Submit your business documents from your profile. The Safra team will review them for verification.", "Complete verification"),
        "agency_forms": ("Make your registration form work for you", "Use choices, phone fields and optional questions to collect what your trip needs. Ask only for information you actually need.", "Explore the form builder"),
        "agency_sharing": ("Your next travelers may be one share away", "Share your trip on WhatsApp or social media. People can discover its details and join through Safra.", "Open my trip"),
        "traveler_companions": ("Good trips can be shared", "On trips that allow companions, you can add them to your registration. Each confirmed participant gets their own ticket.", "Explore trips"),
        "traveler_discover": ("Your next journey is waiting", "Discover upcoming trips from travel agencies and find a journey that suits you.", "Explore trips"),
        "agency_pro": ("Discover Safra Pro", "See the current monthly and yearly plans, their price and duration, before deciding whether to upgrade.", "View Pro plans"),
        "guest_signup": ("Found a trip you like?", "You’ve explored several trips. Create a Safra account to request a place and keep your bookings and tickets together.", "Create an account"),
    },
    "fr": {
        "agency_pro_expiry": ("Votre offre Safra Pro expire bientôt", "Votre période Pro touche à sa fin. Consultez la date d’expiration et renouvelez votre offre depuis la page de facturation pour garder Pro actif.", "Renouveler Pro"),
        "agency_checkin": ("Prêts pour le départ ?", "Scannez les billets QR des voyageurs avec Safra et suivez les arrivées. Vous choisissez quand ouvrir le pointage.", "Ouvrir le pointage"),
        "traveler_ticket": ("Votre billet est prêt", "Votre réservation confirmée comprend un billet QR par participant. Consultez le vôtre et enregistrez-le avant le départ.", "Voir mon billet"),
        "agency_memories": ("Faites durer les souvenirs", "Votre voyage est terminé. Ajoutez vos photos à un dossier Google Drive, puis partagez son lien avec les voyageurs.", "Partager les souvenirs"),
        "traveler_memories": ("Retrouvez les moments du voyage", "Votre agence a partagé des photos de votre voyage. Vos souvenirs vous attendent.", "Voir les souvenirs"),
        "agency_verification": ("Présentez votre agence en confiance", "Déposez vos documents professionnels depuis votre profil. L’équipe Safra les examinera pour vérifier votre agence.", "Faire vérifier mon agence"),
        "agency_forms": ("Un formulaire adapté à votre voyage", "Utilisez des choix, des champs téléphone et des questions facultatives selon vos besoins. Demandez uniquement les informations utiles.", "Explorer le formulaire"),
        "agency_sharing": ("Un partage peut faire découvrir votre voyage", "Partagez votre voyage sur WhatsApp ou les réseaux sociaux. Les voyageurs pourront consulter les détails et s’inscrire sur Safra.", "Ouvrir mon voyage"),
        "traveler_companions": ("Les beaux voyages se partagent", "Si le voyage accepte les accompagnants, ajoutez-les à votre inscription. Chaque participant confirmé reçoit son propre billet.", "Explorer les voyages"),
        "traveler_discover": ("Votre prochaine escapade vous attend", "Découvrez les prochains voyages des agences et trouvez celui qui vous correspond.", "Explorer les voyages"),
        "agency_pro": ("Découvrez Safra Pro", "Consultez les formules mensuelle et annuelle, leurs tarifs et leur durée avant de choisir une offre.", "Voir les offres Pro"),
        "guest_signup": ("Un voyage vous plaît ?", "Vous avez découvert plusieurs voyages. Créez un compte Safra pour demander une place et retrouver vos réservations et billets.", "Créer un compte"),
    },
    "ar": {
        "agency_pro_expiry": ("باقتك في سفرة Pro تنتهي قريبًا", "تقترب نهاية باقتك الحالية. راجع تاريخ انتهائها وجدّدها من صفحة الباقة لمواصلة الاستفادة من Pro.", "تجديد Pro"),
        "agency_checkin": ("هل أنتم مستعدون للانطلاق؟", "امسح تذاكر المسافرين عبر سفرة وتابع من وصل منهم. أنت من يحدد وقت فتح تسجيل الحضور.", "الانتقال إلى تسجيل الحضور"),
        "traveler_ticket": ("تذكرتك جاهزة", "يتضمن حجزك المؤكد تذكرة QR لكل مشارك. افتح تذكرتك واحفظها قبل موعد الرحلة.", "عرض تذكرتي"),
        "agency_memories": ("خلّدوا ذكريات الرحلة", "انتهت رحلتكم. اجمع الصور في مجلد Google Drive وشارك رابطه مع المسافرين.", "مشاركة الذكريات"),
        "traveler_memories": ("لحظات تستحق أن تعيشها مجددًا", "شاركت الوكالة صورًا من رحلتك. ألقِ نظرة على الذكريات التي تنتظرك.", "عرض الذكريات"),
        "agency_verification": ("عرّف المسافرين بوكالتك بثقة", "أرسل وثائق وكالتك المهنية من ملفك. سيراجعها فريق سفرة لتوثيق الوكالة.", "توثيق الوكالة"),
        "agency_forms": ("نموذج تسجيل يناسب رحلتك", "استعمل أسئلة الاختيار وحقول الهاتف والأسئلة الاختيارية حسب حاجتك. اطلب المعلومات الضرورية لرحلتك فقط.", "استكشاف منشئ النماذج"),
        "agency_sharing": ("قد تبدأ رحلة جديدة بمشاركة واحدة", "شارك رحلتك على واتساب أو شبكات التواصل ليطّلع المسافرون على تفاصيلها وينضموا عبر سفرة.", "فتح رحلتي"),
        "traveler_companions": ("الرحلات أجمل مع من تحب", "إذا كانت الرحلة تسمح بالمرافقين، يمكنك إضافتهم أثناء التسجيل. يحصل كل مشارك مؤكد على تذكرته الخاصة.", "استكشاف الرحلات"),
        "traveler_discover": ("رحلتك القادمة بانتظارك", "اكتشف رحلات الوكالات القادمة واختر ما يناسبك منها.", "استكشاف الرحلات"),
        "agency_pro": ("اكتشف سفرة Pro", "اطّلع على الباقتين الشهرية والسنوية وسعر كل منهما ومدتها قبل اختيار الترقية.", "عرض باقات Pro"),
        "guest_signup": ("هل أعجبتك إحدى الرحلات؟", "لقد استكشفت عدة رحلات. أنشئ حسابًا في سفرة لطلب مكان فيها والاحتفاظ بحجوزاتك وتذاكرك معًا.", "إنشاء حساب"),
    },
}


def copy_for(campaign_id: str, locale: str) -> dict:
    title, body, action = COPY.get(locale, COPY["en"])[campaign_id]
    return {"title": title, "body": body, "action_label": action}
