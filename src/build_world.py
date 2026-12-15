"""Build the campus mesh and companion data. Run from the repository root."""
from architecture import *
from ground import ground
from planting import planting
from sculpture import bell
from districts import districts
from sports import sports
from pavilion import pavilion
from aviation import aviation
from horizon import context
from routes import plan
from streets import streets,portal,water_feature
def build():
    import openings
    m=Mesh()
    m.plans=openings.prepare()
    m.extras['_approach']=[]
    main_complex(m)
    library(m)
    import interior_ao
    interior_ao.bake(m)
    districts(m)
    bell(m)
    sports(m)
    aviation(m)
    portal(m)
    water_feature(m)
    g=ground(m)
    streets(m,g)
    pavilion(m)
    plan(g)
    from airsport import tracks
    tracks(m)
    planting(m,g)
    context(m)
    import wings
    wings.build(m)
    m.dump('game/world/campus.bin')
    m.meta('game/world/campus.json')
if __name__=='__main__':build()
