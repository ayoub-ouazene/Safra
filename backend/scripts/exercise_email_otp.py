"""Exercise the live OTP service against a dedicated local SQLite database."""

import argparse
import asyncio
import sys
from getpass import getpass
from pathlib import Path
from uuid import uuid4

from app.core.config import get_settings
from app.modules.email.templates import VERIFICATION_LOCALES
from app.modules.email_otp.contracts import (
    EmailOtpError,
    OtpContext,
    OtpContextKind,
    OtpPurpose,
    OtpTarget,
)
from app.modules.email_otp.service import EmailOtpService
from pydantic import ValidationError
from sqlalchemy import URL, create_engine, inspect, text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import sessionmaker


async def _exercise(service: EmailOtpService, target: OtpTarget, locale: str) -> None:
    current = None
    previous = None
    while True:
        command = input("[issue/resend/verify/verify-previous/quit] ").strip().lower()
        if command == "quit":
            return
        try:
            if command == "issue":
                current = await service.issue(target, locale=locale)
                previous = None
                print("Brevo accepted the email. Check your test inbox.")
            elif command == "resend" and current is not None:
                replacement = await service.resend(
                    current.challenge_id, target, locale=locale
                )
                previous, current = current, replacement
                print("Brevo accepted the replacement. Check your test inbox.")
            elif command in {"verify", "verify-previous"}:
                receipt = current if command == "verify" else previous
                if receipt is None:
                    print("Issue or resend a challenge first.")
                    continue
                service.verify(
                    receipt.challenge_id, target, getpass("Enter the six-digit code: ")
                )
                print("Verification succeeded and the challenge was consumed.")
            else:
                print("Choose a command. Issue a challenge before requesting a resend.")
        except EmailOtpError as error:
            if error.receipt is not None:
                previous, current = current, error.receipt
            print(f"{error.code} {error}")
            if error.retry_after_seconds is not None:
                print(f"Try again in {error.retry_after_seconds} seconds.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--database",
        required=True,
        type=Path,
        help="Path to a migrated OTP-only SQLite file",
    )
    parser.add_argument("--locale", choices=VERIFICATION_LOCALES, default="en")
    args = parser.parse_args()
    if not args.database.is_file():
        parser.error("Provide an existing, migrated local SQLite file.")
    engine = create_engine(
        URL.create("sqlite+pysqlite", database=str(args.database.resolve())),
        hide_parameters=True,
    )
    try:
        with engine.connect() as connection:
            required_tables = {
                "alembic_version",
                "email_otp_challenges",
                "email_otp_rate_buckets",
            }
            if set(inspect(connection).get_table_names()) != required_tables:
                parser.error(
                    "Use the dedicated OTP-only database described in the implementation report."
                )
            if (
                connection.scalar(text("SELECT version_num FROM alembic_version"))
                != "20261217_0007"
            ):
                parser.error(
                    "Apply the OTP migration described in the implementation report."
                )
        recipient = input("Test inbox email: ").strip()
        target = OtpTarget(
            recipient,
            OtpPurpose.REGISTRATION,
            OtpContext(OtpContextKind.REGISTRATION, uuid4()),
        )
        asyncio.run(
            _exercise(
                EmailOtpService(get_settings(), sessionmaker(engine)),
                target,
                args.locale,
            )
        )
    except (SQLAlchemyError, ValidationError):
        print(
            "Check the isolated database and local backend settings.", file=sys.stderr
        )
        return 1
    except (EOFError, KeyboardInterrupt):
        return 0
    finally:
        engine.dispose()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
