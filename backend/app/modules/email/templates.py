from dataclasses import dataclass
from html import escape

from app.modules.email.schemas import EmailContent


@dataclass(frozen=True)
class _VerificationCopy:
    subject: str
    intro: str
    expires: str
    expires_in_one_minute: str
    warning: str
    ignore: str
    footer: str


_COPY = {
    "en": _VerificationCopy(
        subject="Verify your email address",
        intro="You received this email because someone used this address to request verification for a Safra account.",
        expires="This code expires in {minutes} minutes.",
        expires_in_one_minute="This code expires in 1 minute.",
        warning="Keep this code private. Do not share it with anyone.",
        ignore="If you did not request this code, you can ignore this email.",
        footer="The Safra team",
    ),
    "fr": _VerificationCopy(
        subject="Vérifiez votre adresse e-mail",
        intro="Vous recevez cet e-mail parce qu’une vérification de cette adresse a été demandée pour un compte Safra.",
        expires="Ce code expire dans {minutes} minutes.",
        expires_in_one_minute="Ce code expire dans 1 minute.",
        warning="Gardez ce code confidentiel. Ne le communiquez à personne.",
        ignore="Si vous n’avez pas demandé ce code, vous pouvez ignorer cet e-mail.",
        footer="L’équipe Safra",
    ),
    "ar": _VerificationCopy(
        subject="تحقّق من عنوان بريدك الإلكتروني",
        intro="وصلتك هذه الرسالة لأن شخصًا طلب التحقّق من عنوان البريد الإلكتروني هذا لحساب على سفرة.",
        expires="مدة صلاحية هذا الرمز بالدقائق: {minutes}.",
        expires_in_one_minute="تنتهي صلاحية هذا الرمز بعد دقيقة واحدة.",
        warning="حافظ على سرية هذا الرمز ولا تشاركه مع أي شخص.",
        ignore="إذا لم تطلب هذا الرمز، يمكنك تجاهل هذه الرسالة.",
        footer="فريق سفرة",
    ),
}
VERIFICATION_LOCALES = tuple(_COPY)


def render_verification_email(
    *, code: str, expiry_minutes: int, locale: str = "en"
) -> EmailContent:
    """Render the supplied code and expiration for a single email."""
    language = locale.lower().replace("_", "-").split("-", maxsplit=1)[0]
    if language not in _COPY:
        language = "en"
    copy = _COPY[language]
    direction = "rtl" if language == "ar" else "ltr"
    alignment = "right" if language == "ar" else "left"
    expires = (
        copy.expires_in_one_minute
        if expiry_minutes == 1
        else copy.expires.format(minutes=expiry_minutes)
    )
    html_content = f"""<!doctype html>
<html lang="{language}" dir="{direction}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{escape(copy.subject)}</title>
</head>
<body dir="{direction}" style="margin:0;padding:0;background-color:#F8F9FA;color:#202529;font-family:Arial,Tahoma,sans-serif;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
    <tr><td align="center" style="padding:24px 12px;">
      <table role="presentation" dir="{direction}" width="100%" cellspacing="0" cellpadding="0"
             style="max-width:560px;background-color:#FFFFFF;border:1px solid #E2E5E9;">
        <tr><td align="{alignment}" style="padding:24px;font-size:16px;line-height:1.6;">
          <div dir="ltr" style="font-size:24px;font-weight:bold;color:#147D6B;">Safra</div>
          <h1 style="margin:12px 0;font-size:22px;line-height:1.3;">{escape(copy.subject)}</h1>
          <p style="margin:0 0 20px;">{escape(copy.intro)}</p>
          <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
            <tr><td align="center" style="padding:12px;background-color:#E8F4EF;color:#126B5C;">
              <strong dir="ltr" style="display:inline-block;direction:ltr;unicode-bidi:embed;
                        font-family:Consolas,monospace;font-size:30px;letter-spacing:4px;">{escape(code)}</strong>
            </td></tr>
          </table>
          <p style="margin:20px 0 8px;">{escape(expires)}</p>
          <p style="margin:0 0 8px;">{escape(copy.warning)}</p>
          <p style="margin:0 0 20px;">{escape(copy.ignore)}</p>
          <p style="margin:0;padding-top:12px;border-top:1px solid #E2E5E9;
                    color:#626B76;font-size:14px;">{escape(copy.footer)}</p>
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>"""
    text_content = (
        f"Safra\n\n{copy.subject}\n\n{copy.intro}\n\n{code}\n\n"
        f"{expires}\n\n{copy.warning}\n\n{copy.ignore}\n\n{copy.footer}"
    )
    return EmailContent(
        subject=copy.subject, html_content=html_content, text_content=text_content
    )
