from dataclasses import dataclass


@dataclass(frozen=True, repr=False)
class EmailContent:
    subject: str
    html_content: str
    text_content: str
    disable_tracking: bool = False
