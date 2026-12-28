
from dataclasses import dataclass, field

from models.date import Date

@dataclass(slots=True)
class Decoration:
    '''Text placed after a vehicle name'''
    
    text: str
    description: str | None = None
    artist: str | None = None
    website: str | None = None
    enabled: bool = True
    months: list[int] = field(default_factory=list)
    
    def __str__(self):
        return self.text
    
    def is_active(self, date: Date) -> bool:
        if self.months:
            return self.enabled and date.month in self.months
        return self.enabled
