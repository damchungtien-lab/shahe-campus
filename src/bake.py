"""Rebuild world, collision-aware route graph & map, then test clearances."""
from build_world import build
import routes
if __name__=='__main__':
    import reading
    reading.kit()
    build()
    routes.build()
    import route_check
    import rtgeo
    rtgeo.build()

