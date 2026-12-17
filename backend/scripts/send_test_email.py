"""Send one demonstration verification email when invoked from the backend directory."""

import argparse
import asyncio
import sys
from dataclasses import replace

from app.core.config import get_settings
from app.modules.email.service import BrevoEmailService, EmailDeliveryError
from app.modules.email.templates import VERIFICATION_LOCALES, render_verification_email
from pydantic import ValidationError

DEMO_CODE = "012345"


async def _send_demo(recipient: str, locale: str) -> int:
    try:
        settings = get_settings()
    except ValidationError:
        print(
            "Safra backend settings could not be loaded. Check your local environment.",
            file=sys.stderr,
        )
        return 1

    content = render_verification_email(
        code=DEMO_CODE, expiry_minutes=10, locale=locale
    )
    try:
        await BrevoEmailService(settings).send(
            recipient_email=recipient,
            content=replace(content, subject=f"[DEMO] {content.subject}"),
        )
    except EmailDeliveryError as error:
        print(f"{error.code} {error}", file=sys.stderr)
        return 1

    print("Brevo accepted the demonstration email. Check the test inbox for delivery.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--to", required=True, help="Recipient address for the demonstration email"
    )
    parser.add_argument(
        "--locale", choices=VERIFICATION_LOCALES, default="en", help="Email language"
    )
    args = parser.parse_args()
    return asyncio.run(_send_demo(args.to, args.locale))


if __name__ == "__main__":
    raise SystemExit(main())
