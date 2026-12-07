class_name SimTuning
extends Resource
## Every number the offline A-Life sim uses. Instance: data/tuning/sim.tres.
## Probabilities are per in-game day unless the name says per hour.

@export_group("Population")
@export var initial_fill: float = 0.95 ## share of district capacity filled at new game
@export var target_fill: float = 0.95 ## move-ins top the district back up to this
@export var max_move_ins_per_day: int = 2
@export var employment_rate: float = 0.7
@export var elsewhere_job_share: float = 0.35 ## jobs outside the district
@export var burglars_min: int = 3
@export var burglars_max: int = 5
@export var max_relationships: int = 6
@export var memory_cap: int = 12
@export var nickname_chance: float = 0.2
@export var trait_weights: Dictionary = {&"nosy": 1.0, &"brave": 0.8, &"drunk": 0.8, &"paranoid": 0.6, &"gossip": 1.0, &"heavy_sleeper": 0.8, &"night_owl": 0.6, &"dog_owner": 0.7, &"religious": 0.8, &"debtor": 0.7, &"user": 0.6}
@export var haunt_kinds: Array[StringName] = [&"bar", &"diner", &"pizzeria"]

@export_group("Movement")
@export var travel_base_min: int = 2
@export var walk_m_per_min: float = 80.0
@export var night_owl_shift_min: int = 240
@export var elsewhere_position: Vector2 = Vector2(-1800, 200) ## jobs across town: about 25 minutes away
@export var jail_position: Vector2 = Vector2(1600, -900)

@export_group("Money")
@export var wage_per_day: int = 60
@export var dole_per_day: int = 15
@export var user_spend: Vector2i = Vector2i(10, 40)
@export var valuable_worth: int = 80

@export_group("Life events")
@export var p_die: float = 0.00015
@export var old_age_mult: float = 8.0
@export var p_move_away: float = 0.0012
@export var p_move_away_crime: float = 0.004 ## scaled by block crime index / 100
@export var p_move_away_robbed: float = 0.01 ## extra, for a week after being robbed
@export var p_lose_job: float = 0.002
@export var p_find_job: float = 0.03
@export var p_promoted: float = 0.002
@export var p_buy_car: float = 0.004
@export var car_wealth: int = 45
@export var p_debt: float = 0.01
@export var debt_wealth: int = 25
@export var p_start_using: float = 0.0015
@export var p_sick: float = 0.003
@export var robbed_paranoid_chance: float = 0.3
@export var robbed_dog_chance: float = 0.15

@export_group("Crime")
@export var burglary_chance_per_hour: float = 0.15
@export var burglary_sample: int = 10
@export var mugging_chance_per_hour: float = 0.04
@export var robbery_chance_per_day: float = 0.35
@export var robbery_health_hit: float = 4.0
@export var resident_catch: float = 0.1
@export var resident_catch_brave: float = 0.35
@export var max_security_tier: int = 4
@export var crime_index_burglary: float = 8.0
@export var crime_index_mugging: float = 5.0
@export var crime_index_robbery: float = 12.0
@export var crime_index_sale: float = 0.3
@export var crime_index_attack: float = 15.0
@export var crime_index_decay: float = 0.9 ## multiplier per day

@export_group("Police")
@export var pressure_base: float = 0.15
@export var pressure_per_crime: float = 0.01
@export var interrupt_mult: float = 0.25
@export var corner_bust_mult: float = 0.04
@export var detectives: int = 3 ## each works up to 3 cases
@export var witness_evidence: float = 2.0
@export var daily_evidence_max: float = 1.2
@export var arrest_evidence: float = 14.0
@export var case_cold_days: int = 14
@export var jail_days: Vector2i = Vector2i(3, 10)
@export var arrest_job_loss_chance: float = 0.5
@export var bribe_pressure_mult: float = 0.4
@export var bribe_drop_chance: float = 0.1

@export_group("Factions")
@export var turf_start_pressure: float = 50.0
@export var turf_grow: float = 2.0
@export var turf_decay: float = 10.0
@export var member_upkeep: int = 150 ## per member per week
@export var utility_noise: float = 0.25
@export var expand_cost: int = 2000
@export var attack_cost: int = 3000
@export var bribe_cost: int = 4000
@export var bribe_days: int = 7
@export var attack_base_success: float = 0.35
@export var attack_pressure_weight: float = 0.4
@export var attack_injury_chance: float = 0.4
@export var attack_death_chance: float = 0.1
@export var attack_relationship_hit: float = 25.0
@export var attack_relationship_max: float = -10.0 ## only attack factions at or below this
@export var attack_grudge: float = 40.0
@export var faction_start_relationship: float = -20.0
@export var vacuum_days: Vector2i = Vector2i(7, 21)
@export var max_factions: int = 4
@export var crew_start_treasury: int = 1500

@export_group("Economy")
@export var cost_spread: Vector2 = Vector2(0.8, 1.25) ## daily costs vs the def, rolled per business
@export var start_health: Vector2 = Vector2(22.0, 85.0)
@export var health_gain: float = 12.0 ## health per day per 100% margin
@export var normal_foot_traffic: float = 45.0 ## revenue is as listed at this foot traffic...
@export var normal_crime: float = 20.0 ## ...and this crime index
@export var crime_revenue_scale: float = 200.0 ## each point of crime above normal costs 1/this of revenue
@export var close_health: float = 20.0
@export var close_after_days: int = 14
@export var reopen_min_days: int = 10
@export var reopen_chance: float = 0.08
@export var foot_traffic_base: float = 40.0
@export var foot_traffic_per_business: float = 8.0
@export var value_drift: float = 0.05

@export_group("Rumors")
@export var rumor_lifetime_days: int = 14
@export var rumor_slow_chance: float = 0.25 ## non-Gossips pass it on with this chance per day
@export var rumor_grudge: float = 10.0
@export var rumor_tip_chance: float = 0.1
@export var rumor_evidence: float = 1.0
