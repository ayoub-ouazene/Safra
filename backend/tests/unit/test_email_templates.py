import pytest
from app.modules.email.templates import render_verification_email


@pytest.mark.parametrize(
    ("locale", "language", "direction", "subject", "expiration", "warning", "ignore"),
    [
        (
            "en",
            "en",
            "ltr",
            "Verify your email address",
            "This code expires in 17 minutes.",
            "Do not share it with anyone.",
            "you can ignore this email.",
        ),
        (
            "fr-FR",
            "fr",
            "ltr",
            "Vérifiez votre adresse e-mail",
            "Ce code expire dans 17 minutes.",
            "Ne le communiquez à personne.",
            "vous pouvez ignorer cet e-mail.",
        ),
        (
            "ar_DZ",
            "ar",
            "rtl",
            "تحقّق من عنوان بريدك الإلكتروني",
            "مدة صلاحية هذا الرمز بالدقائق: 17.",
            "ولا تشاركه مع أي شخص.",
            "يمكنك تجاهل هذه الرسالة.",
        ),
    ],
)
def test_verification_email_is_localized(
    locale, language, direction, subject, expiration, warning, ignore
):
    content = render_verification_email(code="004231", expiry_minutes=17, locale=locale)

    assert content.subject == subject
    assert f'<html lang="{language}" dir="{direction}">' in content.html_content
    assert '<strong dir="ltr"' in content.html_content
    assert ">004231</strong>" in content.html_content
    assert "\n\n004231\n\n" in content.text_content
    for rendered in (content.html_content, content.text_content):
        for expected in ("Safra", subject, expiration, warning, ignore):
            assert expected in rendered


@pytest.mark.parametrize(
    ("locale", "expiration"),
    [
        ("en", "This code expires in 1 minute."),
        ("fr", "Ce code expire dans 1 minute."),
        ("ar", "تنتهي صلاحية هذا الرمز بعد دقيقة واحدة."),
    ],
)
def test_single_minute_expiration(locale, expiration):
    content = render_verification_email(code="001234", expiry_minutes=1, locale=locale)
    assert expiration in content.html_content
    assert expiration in content.text_content


def test_html_escapes_the_supplied_code_and_falls_back_to_english():
    supplied_code = '<img src=x onerror="alert(1)">&'
    content = render_verification_email(
        code=supplied_code, expiry_minutes=5, locale="unsupported"
    )

    assert '<html lang="en" dir="ltr">' in content.html_content
    assert supplied_code not in content.html_content
    assert "&lt;img src=x onerror=&quot;alert(1)&quot;&gt;&amp;" in content.html_content
    assert supplied_code in content.text_content
