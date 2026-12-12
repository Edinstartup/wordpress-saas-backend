"""Asset registry: every asset function registers itself with metadata."""

from collections import OrderedDict

BUDGETS = {"small": (100, 1500), "medium": (1500, 5000), "large": (5000, 15000)}

ASSETS = OrderedDict()


def asset(name, budget="small", origin="ground", category="misc", notes=""):
    """Decorator. origin: ground | top | center | custom (as modelled)."""

    def deco(fn):
        ASSETS[name] = dict(name=name, fn=fn, budget=budget, origin=origin,
                            category=category, notes=notes)
        return fn

    return deco
