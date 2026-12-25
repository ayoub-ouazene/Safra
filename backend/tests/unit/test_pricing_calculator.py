from decimal import Decimal
import pytest
from pydantic import ValidationError
from app.modules.pricing.calculator import EstimateRequest, calculate


def budget(**changes):
    return EstimateRequest.model_validate({'capacity':40,'travelers':30,
        'costs':[{'name':'Bus','basis':'fixed','unit_cost':'60000','quantity':1},
                 {'name':'Meals','basis':'per_traveler','unit_cost':'500','quantity':2}],
        'target_profit':'30000', **changes})


def test_costs_target_and_rounding():
    result=calculate(budget())
    assert result['suggested_price']=='4000.00'
    assert result['fixed_cost']=='60000.00'
    assert result['variable_cost_per_traveler']=='1000.00'
    assert result['current']['profit']=='30000.00'
    assert result['break_even_travelers']==20
    assert result['target_travelers']==30
    assert [s['travelers'] for s in result['scenarios']]==[20,30,40]
    assert result['scenarios'][0]['profit']=='0.00'


def test_contingency_and_revenue_fee_are_both_accounted_for():
    result=calculate(budget(contingency_percent='10',revenue_fee_percent='5',rounding_dzd=50))
    assert result['suggested_price']=='4550.00'
    assert result['current']['reserve']=='9000.00'
    assert result['current']['fees']=='6825.00'
    assert result['current']['profit']=='30675.00'
    assert result['current']['meets_target']


@pytest.mark.parametrize('price,warning', [('500','break_even_unreachable'),('1500','break_even_unreachable'),('2900','below_break_even')])
def test_manual_prices_expose_losses_and_capacity_risk(price,warning):
    result=calculate(budget(selling_price=price))
    assert warning in result['warnings']
    assert 'below_target' in result['warnings']
    assert result['suggested_price']=='4000.00'  # Manual price does not rewrite the recommendation.


def test_free_and_variable_only_trips_have_defined_results():
    result=calculate(budget(costs=[{'basis':'fixed','unit_cost':'0','quantity':1}],target_profit='0'))
    assert result['suggested_price']=='0.00' and result['break_even_travelers']==0
    result=calculate(budget(costs=[{'basis':'per_traveler','unit_cost':'100','quantity':1}],target_profit='0',rounding_dzd=1))
    assert result['suggested_price']=='100.00' and result['break_even_travelers']==0


def test_cent_rounding_does_not_undershoot_profit_target():
    result=calculate(budget(capacity=3,travelers=3,costs=[{'basis':'fixed','unit_cost':'100.01','quantity':1}],target_profit='0.01',rounding_dzd=1))
    assert result['suggested_price']=='34.00'
    assert Decimal(result['current']['profit']) >= Decimal('0.01')
    assert result['current']['break_even_price']=='33.34'


def test_extreme_budgets_explain_why_the_price_cannot_be_used():
    result = calculate(budget(capacity=1, travelers=1,
        costs=[{'basis':'fixed','unit_cost':'1000000000','quantity':1000}]))
    assert result['warnings'][0] == 'price_limit'
    assert Decimal(result['suggested_price']) > Decimal('1000000000')


@pytest.mark.parametrize('changes', [{'travelers':0},{'travelers':41},{'capacity':501},{'costs':[]},
    {'target_profit':'-1'},{'revenue_fee_percent':'100'},{'contingency_percent':'NaN'},
    {'costs':[{'basis':'fixed','unit_cost':'1.001','quantity':1}]},{'rounding_dzd':0}])
def test_invalid_or_unbounded_inputs_are_rejected(changes):
    with pytest.raises(ValidationError): budget(**changes)
