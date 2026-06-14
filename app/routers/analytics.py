@router.get("/analytics")
def analytics(db: Session = Depends(get_db)):

    return {
        "flags": db.query(Flag).count(),
        "configs": db.query(Config).count(),
        "rules": db.query(Rule).count(),
        "clients": db.query(Client).count()
    }