from fastapi import FastAPI

app = FastAPI(
    title="Safra API",
    version="0.1.0",
    description="Safra MVP backend API.",
)


@app.get("/health", tags=["system"])
def health_check() -> dict[str, str]:
    return {"status": "ok"}
