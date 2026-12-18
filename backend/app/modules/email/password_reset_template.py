from dataclasses import dataclass
from html import escape

from app.modules.email.schemas import EmailContent


@dataclass(frozen=True)
class _ResetCopy:
    subject: str
    intro: str
    button: str
    expiration: str
    ignore: str


_COPY = {
    "en": _ResetCopy(
        "Reset your Safra password",
        "We received a request to reset the password for your Safra account.",
        "Reset password",
        "This link expires in {minutes} minutes.",
        "If you did not request a password reset, you can ignore this email.",
    ),
    "fr": _ResetCopy(
        "Réinitialisez votre mot de passe Safra",
        "Nous avons reçu une demande de réinitialisation du mot de passe de votre compte Safra.",
        "Réinitialiser le mot de passe",
        "Ce lien expire dans {minutes} minutes.",
        "Si vous n’avez pas demandé cette réinitialisation, vous pouvez ignorer cet e-mail.",
    ),
    "ar": _ResetCopy(
        "إعادة تعيين كلمة مرور سفرة",
        "تلقّينا طلبًا لإعادة تعيين كلمة مرور حسابك على سفرة.",
        "إعادة تعيين كلمة المرور",
        "تنتهي صلاحية هذا الرابط بعد {minutes} دقيقة.",
        "إذا لم تطلب إعادة تعيين كلمة المرور، يمكنك تجاهل هذه الرسالة.",
    ),
}


def render_password_reset_email(
    *, link: str, expiry_minutes: int, locale: str
) -> EmailContent:
    language = locale.lower().replace("_", "-").split("-", maxsplit=1)[0]
    if language not in _COPY:
        language = "en"
    copy = _COPY[language]
    direction = "rtl" if language == "ar" else "ltr"
    alignment = "right" if language == "ar" else "left"
    expires = copy.expiration.format(minutes=expiry_minutes)
    html_content = f"""<!doctype html>
<html lang="{language}" dir="{direction}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{escape(copy.subject)}</title>
</head>
<body dir="{direction}" style="margin:0;padding:16px;background:#F8F9FA;color:#202529;font-family:Arial,Tahoma,sans-serif;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
    <tr><td align="center">
      <table role="presentation" dir="{direction}" width="100%" cellspacing="0" cellpadding="0"
             style="max-width:560px;background:#FFFFFF;border:1px solid #E2E5E9;">
        <tr><td align="{alignment}" style="padding:24px;font-size:16px;line-height:1.6;">
          <div dir="ltr" style="font-size:24px;font-weight:bold;color:#147D6B;">Safra</div>
          <h1 style="font-size:22px;">{escape(copy.subject)}</h1>
          <p>{escape(copy.intro)}</p>
          <a href="{escape(link, quote=True)}"
             style="display:inline-block;padding:12px 20px;background:#126B5C;color:#FFFFFF;
                    font-weight:bold;text-decoration:none;border-radius:6px;">{escape(copy.button)}</a>
          <p>{escape(expires)}</p>
          <p>{escape(copy.ignore)}</p>
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>"""
    text_content = (
        f"Safra\n\n{copy.subject}\n\n{copy.intro}\n\n{copy.button}\n{link}\n\n"
        f"{expires}\n\n{copy.ignore}"
    )
    return EmailContent(copy.subject, html_content, text_content, disable_tracking=True)
