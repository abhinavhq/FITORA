"""Owner-recorded availability, shared by ordinary generation and AI inventory cards."""
from fastapi import HTTPException
from pydantic import ValidationError
from .atelier import AtelierDocument


async def ready_inventory(db, user, inventory):
    if not inventory:
        return []
    rows = await db(user, 'atelier_workspaces', query={'limit': '1'})
    try:
        document = AtelierDocument.model_validate(rows[0]['document'] if rows else {})
    except (ValidationError, KeyError, TypeError):
        raise HTTPException(503, 'Recorded garment availability could not be loaded. Please retry.')
    unavailable = {str(row.item_id) for row in document.laundry if row.status != 'ready'}
    return [item for item in inventory if item['id'] not in unavailable and not item.get('archived', False)]
