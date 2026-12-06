from pathlib import Path
from typing import Annotated

from fastapi import Depends, HTTPException, Request, status


def get_database_path(request: Request) -> Path:
    path = getattr(request.app.state, "database_path", None)
    if path is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Assessment database unavailable",
        )
    return path


DatabasePath = Annotated[Path, Depends(get_database_path)]
