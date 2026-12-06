from dataclasses import dataclass, field

from ..schemas.auth import UserRole


@dataclass(frozen=True)
class DemoUser:
    id: int
    name: str
    email: str
    role: UserRole
    password_hash: str = field(repr=False)


DEMO_USERS = (
    DemoUser(
        id=1,
        name="Dr. Ahmed",
        email="doctor@demo.com",
        role="DOCTOR",
        password_hash=(
            "$argon2id$v=19$m=65536,t=3,p=4$jnHlJ6n8VZnvMDLJzapb2A"
            "$F4+wFCX2RECbPpNe5H0LRm1yqmRBQf9WA1WxR/ukQaI"
        ),
    ),
    DemoUser(
        id=2,
        name="Demo Auditor",
        email="auditor@demo.com",
        role="AUDITOR",
        password_hash=(
            "$argon2id$v=19$m=65536,t=3,p=4$QtY39uflyIz7fK+7qSYIkQ"
            "$rF+4Isx+8CNt8v27N6QaPeDLfPvIMrZa6zCvnzRkzJY"
        ),
    ),
)

USERS_BY_EMAIL = {user.email: user for user in DEMO_USERS}
USERS_BY_SUBJECT = {str(user.id): user for user in DEMO_USERS}
