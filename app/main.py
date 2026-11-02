from fastapi import Depends, FastAPI
from pydantic import BaseModel
from sqlalchemy import select, text
from sqlalchemy.orm import Session

from db import get_db
from models import Book

app = FastAPI(title="Library API")

class BookIn(BaseModel):
    title: str
    year: int | None = None
    author_id: int
    genre_id: int

@app.get("/health")
def health(db: Session = Depends(get_db)):
    db.execute(text("SELECT 1"))
    return {"status": "ok"}

@app.get("/books")
def list_books(db: Session = Depends(get_db)):
    books = db.scalars(select(Book)).all()
    return books

@app.post("/books", status_code=201)
def create_book(payload: BookIn, db: Session = Depends(get_db)):
    book = Book(**payload.model_dump())
    db.add(book)
    db.commit()
    db.refresh(book)
    return book