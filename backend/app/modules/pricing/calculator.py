from decimal import Decimal, ROUND_CEILING, ROUND_HALF_UP
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

Money = Annotated[Decimal, Field(ge=0, le=1_000_000_000, max_digits=12, decimal_places=2, allow_inf_nan=False)]
Percent = Annotated[Decimal, Field(ge=0, le=50, max_digits=4, decimal_places=2, allow_inf_nan=False)]
CENT = Decimal('0.01')
ONE = Decimal(1)


class CostItem(BaseModel):
    name: str = Field(default='', max_length=80)
    basis: Literal['fixed', 'per_traveler']
    unit_cost: Money
    quantity: int = Field(ge=1, le=1000)
    model_config = ConfigDict(extra='forbid')


class EstimateRequest(BaseModel):
    capacity: int = Field(ge=1, le=500)
    travelers: int = Field(ge=1, le=500)
    costs: list[CostItem] = Field(min_length=1, max_length=30)
    target_profit: Money = Decimal(0)
    contingency_percent: Percent = Decimal(0)
    revenue_fee_percent: Annotated[Decimal, Field(ge=0, le=30, max_digits=4, decimal_places=2, allow_inf_nan=False)] = Decimal(0)
    rounding_dzd: Literal[1, 10, 50, 100, 500] = 50
    selling_price: Money | None = None
    model_config = ConfigDict(extra='forbid')

    @model_validator(mode='after')
    def check_capacity(self):
        if self.travelers > self.capacity:
            raise ValueError('Paying travelers cannot exceed capacity.')
        return self


def amount(value: Decimal) -> str:
    return str(value.quantize(CENT, rounding=ROUND_HALF_UP))


def calculate(data: EstimateRequest) -> dict:
    fixed = sum((c.unit_cost * c.quantity for c in data.costs if c.basis == 'fixed'), Decimal(0))
    variable = sum((c.unit_cost * c.quantity for c in data.costs if c.basis == 'per_traveler'), Decimal(0))
    buffer = ONE + data.contingency_percent / 100
    retained = ONE - data.revenue_fee_percent / 100
    step = Decimal(data.rounding_dzd)

    def suggested(n: int) -> Decimal:
        exact = ((fixed + variable * n) * buffer + data.target_profit) / (n * retained)
        return (exact / step).to_integral_value(rounding=ROUND_CEILING) * step

    recommended = suggested(data.travelers)
    price = data.selling_price if data.selling_price is not None else recommended

    def scenario(n: int) -> dict:
        base = fixed + variable * n
        reserve = base * (buffer - ONE)
        cost = base + reserve
        revenue = price * n
        fees = revenue * (ONE - retained)
        profit = revenue - fees - cost
        # Round the displayed required budget up, so cent-level rounding cannot underprice a trip.
        break_even_price = (cost / (n * retained)).quantize(CENT, rounding=ROUND_CEILING)
        return {'travelers': n, 'revenue': amount(revenue), 'base_cost': amount(base),
            'reserve': amount(reserve), 'fees': amount(fees), 'total_cost': amount(cost + fees),
            'profit': amount(profit), 'suggested_price': amount(suggested(n)),
            'break_even_price': amount(break_even_price), 'meets_target': profit >= data.target_profit}

    current = scenario(data.travelers)
    contribution = price * retained - variable * buffer
    break_even = int((fixed * buffer / contribution).to_integral_value(rounding=ROUND_CEILING)) if contribution > 0 else (0 if fixed == 0 and contribution == 0 else None)
    target_count = int(((fixed * buffer + data.target_profit) / contribution).to_integral_value(rounding=ROUND_CEILING)) if contribution > 0 else (0 if fixed == 0 and data.target_profit == 0 and contribution == 0 else None)
    warnings = []
    if price > Decimal('1000000000'):
        warnings.append('price_limit')
    if break_even is None or break_even > data.capacity:
        warnings.append('break_even_unreachable')
    elif break_even > data.travelers:
        warnings.append('below_break_even')
    if not current['meets_target']:
        warnings.append('below_target')
    scenario_counts = sorted({max(1, (data.capacity + 1) // 2), max(1, (data.capacity * 3 + 3) // 4), data.capacity})
    return {'suggested_price': amount(recommended), 'selling_price': amount(price),
        'fixed_cost': amount(fixed), 'variable_cost_per_traveler': amount(variable),
        'break_even_travelers': break_even, 'target_travelers': target_count,
        'current': current, 'scenarios': [scenario(n) for n in scenario_counts], 'warnings': warnings}
