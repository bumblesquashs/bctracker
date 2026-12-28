
from __future__ import annotations
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from models.agency import Agency

from dataclasses import dataclass, field

from models.amenity import Amenity
from models.context import Context
from models.date import Date
from models.decoration import Decoration
from models.model import Model, ModelCategory

import helpers
import repositories

@dataclass(slots=True)
class Vehicle:
    '''A public transportation vehicle'''
    
    agency: Agency
    id: str
    name: str
    order_id: int | None = None
    model: Model | None = None
    year: int | None = None
    decorations: list[Decoration] = field(default_factory=list)
    visible: bool = True
    demo: bool = False,
    livery: str | None = None
    length: float | None = None
    length_units: str | None = None
    fuel: str | None = None
    capacity: dict[str, str] = field(default_factory=dict)
    amenities: list[Amenity] = field(default_factory=list)
    old_id: str | None = None
    old_agency_id: str | None = None
    new_id: str | None = None
    new_agency_id: str | None = None
    
    key: tuple = field(init=False)
    
    @property
    def context(self):
        '''The context for this vehicle'''
        return self.agency.context
    
    @property
    def url_id(self):
        '''The ID to use when making vehicle URLs'''
        return self.id
    
    @property
    def is_known(self):
        return not self.id.startswith('-')
    
    @property
    def year_model(self):
        if self.model:
            if self.year:
                return f'{self.year} {self.model}'
            return str(self.model)
        return None
    
    @property
    def icon(self) -> str:
        if self.model:
            return self.model.type.icon
        return 'model/type/ghost'
    
    @property
    def model_category(self) -> ModelCategory:
        if self.model:
            return self.model.type.category
        return ModelCategory.VEHICLE
    
    def __post_init__(self):
        self.key = helpers.key(self.name)
    
    def __str__(self):
        if self.is_known:
            return self.name
        return f'Unknown {self.context.format_model_category()}'
    
    def __hash__(self):
        return hash((self.agency, self.id))
    
    def __eq__(self, other):
        return self.agency == other.agency and self.id == other.id and self.order_id == other.order_id
    
    def __lt__(self, other):
        if self.key == other.key:
            return self.agency < other.agency
        return self.key < other.key
    
    def url(self, *args, **kwargs):
        return self.context.url('fleet', self, *args, **kwargs)
    
    def active_decoration(self, date: Date) -> Decoration | None:
        for decoration in self.decorations:
            if decoration.is_active(date):
                return decoration
        return None
    
    def find_old(self) -> Vehicle | None:
        if self.old_id:
            if self.old_agency_id:
                context = Context.find(agency_id=self.old_agency_id)
            else:
                context = self.agency.context
            return repositories.order.find_vehicle(context, self.old_id)
        return None
    
    def find_new(self) -> Vehicle | None:
        if self.new_id:
            if self.new_agency_id:
                context = Context.find(agency_id=self.new_agency_id)
            else:
                context = self.agency.context
            return repositories.order.find_vehicle(context, self.new_id)
        return None
