
from dataclasses import dataclass

@dataclass(slots=True)
class Decoration:
    '''Text placed after a vehicle name'''
    
    text: str
    description: str | None = None
    artist: str | None = None
    website: str | None = None
    enabled: bool = True
    
    def __str__(self):
        return self.text
