"""Entrypoint for the Veriqoo Telegram Bot backed by the inspection pipeline."""

from __future__ import annotations

import logging
import os
import sys
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

load_dotenv(BASE_DIR / ".env")
load_dotenv(BASE_DIR / "backend" / ".env")

from backend.app.api.dependencies import (
    get_account_linking_service,
    get_inspection_execution_service,
)
from backend.app.telegram.adapter import TelegramBotAdapter
from backend.app.telegram.bot import build_telegram_application

logging.basicConfig(
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
    level=logging.INFO,
)
logger = logging.getLogger(__name__)


def main() -> None:
    """Initialize Veriqoo services and run Telegram bot polling."""
    token = (os.getenv("TELEGRAM_BOT_TOKEN") or "").strip()
    if not token:
        raise RuntimeError(
            f"TELEGRAM_BOT_TOKEN is not set. Check your .env file at {BASE_DIR / '.env'}."
        )

    execution_service = get_inspection_execution_service()
    inspection_service = execution_service.service
    account_linking_service = get_account_linking_service()

    adapter = TelegramBotAdapter(
        inspection_service=inspection_service,
        execution_service=execution_service,
        account_linking_service=account_linking_service,
    )

    app = build_telegram_application(token=token, adapter=adapter)
    logger.info("Veriqoo Telegram Bot started. Waiting for updates...")
    app.run_polling()


if __name__ == "__main__":
    main()
