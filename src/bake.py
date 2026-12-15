"""Rebuild world, collision-aware route graph & map, then test clearances."""
from build_world import build
import routes
if __name__=='__main__':
    import reading, fittings, equipment
    equipment.basket()
    equipment.soccer()
    equipment.tennis()
    equipment.volleyball()
    reading.kit()
    fittings.run()
    build()
    routes.build()
    import footmap
    footmap.build()
    import route_check
    import rtgeo
    rtgeo.build()

