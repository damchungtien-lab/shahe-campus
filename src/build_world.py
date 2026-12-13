"""Build the campus mesh and companion data. Run from the repository root."""
from architecture import *
from ground import ground
from planting import planting
from sculpture import bell
from districts import districts
from sports import sports
def build():
    m=Mesh()
    m.extras['_approach']=[]
    main_complex(m)
    library(m)
    districts(m)
    bell(m)
    sports(m)
    g=ground(m)
    planting(m,g)
    m.dump('game/world/campus.bin')
    m.meta('game/world/campus.json')
if __name__=='__main__':build()
