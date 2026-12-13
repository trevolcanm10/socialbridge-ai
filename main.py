from fastapi import FastAPI

from api.router import router

app = FastAPI(title="SocialBridge AI")
app.include_router(router)
