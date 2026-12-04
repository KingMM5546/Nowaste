"""Offline design model for #30 and #44. It uses no game runtime or save data."""

import argparse
import csv
import random
import sys
from dataclasses import asdict, dataclass
from itertools import groupby


# Item name, mass in grams, credits, serial processing time in milliseconds.
LITTER = (
    ("Food wrapper", 15, 1, 1300),
    ("Crushed can", 35, 2, 1500),
    ("Plastic bottle", 75, 1, 1500),
    ("Cardboard", 160, 2, 1800),
    ("Scrap bracket", 520, 3, 2200),
    ("Refuse bag", 850, 2, 2500),
)
SEED = 3044
INITIAL_WASTE = (0, 1, 2, 3, 5, 0, 2, 4, 1, 0, 3, 0)
GENERATION_MIX = (0, 0, 0, 1, 1, 2, 2, 2, 3, 4, 5, 5)
BASE_GENERATION = (8, 8, 9, 9, 10, 5, 6)
SHIFT_SECONDS = (180, 180, 180, 180, 180, 55, 70)
MINIMUMS = (48, 60, 72, 82)
CUT_PERCENT = (45, 50, 55, 60)
POLLUTION_TIERS = ((65, 8000), (45, 5000), (24, 2000), (0, 0))
COLLAPSE_DAYS = 3
WIN_BACKLOG = 20
LOW_BACKLOG = 12
RESERVE_BUFFER = 4


# Upgrade name, price, first orderable (week, day), collection/travel ms per item.
TOOLS = (
    ("Hands", 0, (1, 1), 19500),
    ("Long-Reach Grabber", 8, (1, 1), 14300),
    ("Route Cart", 37, (1, 4), 10500),
    ("Sorting Rack", 57, (2, 4), 8250),
)
SCENARIOS = ("balanced", "saving", "investing", "overpaying", "recovery")
RECOVERY_WORK_PERCENT = {3: 0, 4: 50}


@dataclass
class Day:
    scenario: str
    week: int
    day: int
    generated: int
    processed: int
    gross: int
    upkeep: int
    due_so_far: int
    bought: str
    capex: int
    paid: int
    prepaid: int
    voss_credit: int
    arrears: int
    cash: int
    backlog: int
    next_shift_extra_ms: int
    result: str


def backlogged_delay(count):
    return next(delay for threshold, delay in POLLUTION_TIERS if count >= threshold)


def invoice(week, gross):
    cut = (gross * CUT_PERCENT[week - 1] + 99) // 100
    return max(MINIMUMS[week - 1], cut)


def reserve_cash(week, day, gross_week, arrears, voss_credit):
    # Budget only 6 gross per remaining regular shift and 2 per recovery day.
    regular_days = max(0, 5 - day)
    recovery_days = min(2, 7 - day)
    future_gross = 6 * regular_days + 2 * recovery_days
    future_net = 4 * regular_days + recovery_days
    return max(0, invoice(week, gross_week + future_gross) + arrears - voss_credit - future_net) + RESERVE_BUFFER


def collection_count(queue, time_ms, handling_ms):
    spent = 0
    for index, item in enumerate(queue):
        spent += handling_ms + LITTER[item][3]
        if spent > time_ms:
            return index
    return len(queue)


def simulate(scenario, seed=SEED, generation_percent=100, work_percent=100):
    rng = random.Random(seed)
    queue = list(INITIAL_WASTE)
    cash = gross_week = arrears = voss_credit = missed = critical = owned = equipped = 0
    equip_on = None
    records = []

    for week in range(1, 5):
        for day in range(1, 8):
            opening_cash = cash
            opening_count = len(queue)
            opening_voss_credit = voss_credit
            opening_arrears = arrears
            if equip_on == (week, day):
                equipped = owned
                equip_on = None

            generated = (generation_percent * (BASE_GENERATION[day - 1] + week - 1) + 50) // 100
            queue.extend(GENERATION_MIX[int(rng.random() * len(GENERATION_MIX))] for _ in range(generated))
            time_ms = SHIFT_SECONDS[day - 1] * 10 * work_percent
            if scenario == "recovery" and week == 1:
                time_ms = time_ms * RECOVERY_WORK_PERCENT.get(day, 100) // 100
            if scenario == "recovery" and week >= 2:
                # A better rehearsed route fits more effective work into the same clock.
                time_ms = time_ms * 120 // 100
            if (week, day) == (1, 1):
                # Seven reachable onboarding pickups in the base route, with a fixed order.
                processed = min(7, (7 * work_percent) // 100)
            else:
                handling = TOOLS[equipped][3] + backlogged_delay(opening_count)
                processed = collection_count(queue, time_ms, handling)
            gross = sum(LITTER[item][2] for item in queue[:processed])
            del queue[:processed]
            upkeep = min(gross, 2 if day <= 5 else 1) if (week, day) != (1, 1) else 0
            cash += gross - upkeep
            gross_week += gross
            due = invoice(week, gross_week) + arrears

            bought = ""
            capex = 0
            if scenario != "saving" and owned + 1 < len(TOOLS) and equip_on is None:
                name, price, available, _ = TOOLS[owned + 1]
                reserve = 0 if scenario == "investing" or owned == 0 else reserve_cash(
                    week, day, gross_week, arrears, voss_credit
                )
                arrives_in_campaign = owned == 0 or week < 4
                if day <= 5 and arrives_in_campaign and (week, day) >= available and cash >= price + reserve:
                    bought, capex = name, price
                    cash -= capex
                    owned += 1
                    # The first purchase is usable immediately. Later orders arrive next week.
                    if owned == 1:
                        equipped = owned
                    else:
                        equip_on = (week + 1, 1)

            result = ""
            paid = prepaid = 0
            critical = critical + 1 if len(queue) >= POLLUTION_TIERS[0][0] else 0
            if day == 7:
                from_credit = min(due, voss_credit)
                voss_credit -= from_credit
                from_cash = min(due - from_credit, cash)
                cash -= from_cash
                paid = from_credit + from_cash
                arrears = due - paid
                missed = missed + 1 if arrears else 0
                gross_week = 0
                if scenario == "overpaying" and week < 4:
                    prepaid = min(cash, max(0, MINIMUMS[week] - voss_credit))
                    cash -= prepaid
                    voss_credit += prepaid

            if critical >= COLLAPSE_DAYS:
                result = "Environmental loss"
            elif missed >= 2:
                result = "Financial loss"
            elif (week, day) == (4, 7):
                prior_settlement = records[-7]
                win_limit = min(WIN_BACKLOG, max(LOW_BACKLOG, prior_settlement.backlog))
                targets_met = arrears == 0 and len(queue) <= win_limit
                result = "Win" if targets_met else "Survived below target"

            assert len(queue) == opening_count + generated - processed
            assert cash + voss_credit == opening_cash + opening_voss_credit + gross - upkeep - capex - paid
            assert arrears == (due - paid if day == 7 else opening_arrears)
            assert min(cash, voss_credit, arrears, processed, len(queue)) >= 0
            records.append(Day(scenario, week, day, generated, processed, gross, upkeep, due,
                               bought, capex, paid, prepaid, voss_credit, arrears, cash,
                               len(queue), backlogged_delay(len(queue)), result))
            if result:
                return records
    return records


def weekly_summary(records):
    for _, days in groupby(records, key=lambda row: row.week):
        rows = list(days)
        end = rows[-1]
        yield dict(scenario=end.scenario, week=end.week, through_day=end.day,
                   generated=sum(row.generated for row in rows), processed=sum(row.processed for row in rows),
                   gross=sum(row.gross for row in rows), upkeep=sum(row.upkeep for row in rows),
                   capex=sum(row.capex for row in rows), due=end.due_so_far,
                   settled=end.day == 7, paid=end.paid, prepaid=end.prepaid, voss_credit=end.voss_credit,
                   arrears=end.arrears, cash=end.cash, backlog=end.backlog, result=end.result)


def check_baseline():
    runs = {scenario: simulate(scenario) for scenario in SCENARIOS}
    assert runs == {scenario: simulate(scenario) for scenario in SCENARIOS}
    five_payouts = [LITTER[item][2] for item in INITIAL_WASTE[:5]]
    assert sum(five_payouts[:4]) < TOOLS[1][1] == sum(five_payouts)
    assert runs["balanced"][0].gross == 10 and runs["balanced"][0].cash == 2
    assert runs["balanced"][-1].result == "Win"
    assert runs["saving"][-1].result == "Environmental loss"
    assert runs["investing"][-1].result == "Financial loss"
    assert runs["overpaying"][6].cash == 0 and runs["overpaying"][6].voss_credit > 0
    assert runs["recovery"][6].arrears > 0 and runs["recovery"][13].arrears == 0
    assert runs["recovery"][-1].result == "Win"
    empty = simulate("balanced", generation_percent=0, work_percent=0)
    assert not any(row.paid or row.gross or row.upkeep or row.capex for row in empty)
    assert empty[-1].result == "Financial loss"
    assert collection_count([0], 20799, 19500) == 0
    assert collection_count([0], 20800, 19500) == 1
    print("PASS baseline strategies, determinism, recovery, empty shift, and processing boundary")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scenario", choices=SCENARIOS, action="append")
    parser.add_argument("--seed", type=int, default=SEED)
    parser.add_argument("--generation-percent", type=int, default=100)
    parser.add_argument("--work-percent", type=int, default=100)
    parser.add_argument("--daily", action="store_true", help="include every day in the CSV")
    parser.add_argument("--check", action="store_true", help="verify the baseline fixtures and exit")
    args = parser.parse_args()
    if args.check:
        check_baseline()
        return
    if min(args.generation_percent, args.work_percent) < 0:
        parser.error("percentages must be nonnegative")
    for index, scenario in enumerate(args.scenario or SCENARIOS):
        rows = simulate(scenario, args.seed, args.generation_percent, args.work_percent)
        data = [asdict(row) for row in rows] if args.daily else list(weekly_summary(rows))
        if index == 0:
            writer = csv.DictWriter(sys.stdout, fieldnames=data[0], lineterminator="\n")
            writer.writeheader()
        writer.writerows(data)


if __name__ == "__main__":
    main()
