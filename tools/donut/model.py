"""Assemble two outfits on one unchanged campaign hierarchy."""
from pathlib import Path
from groom import Groom

HERE=Path(__file__).resolve().parent
def assemble(base,source,density,data,preview):
    import body, plume, paws, finery
    wear=[Groom(source,density) for _ in range(2)]
    body.build(base)
    plume.build(base)
    face=(HERE/'portrait.py').exists()
    if not preview or face:
        import portrait
        portrait.build(base)
    for i,mode in enumerate(wear):
        paws.build(mode,royal=bool(i))
        finery.build(mode,royal=bool(i))
        if i and (not preview or (face and (HERE/'shades.py').exists())):
            import shades
            shades.build(mode)
    if preview and not face:
        fallback=Groom(source,0)
        fallback.stock(data/'source.bin')
        for key in ('head','eyes','earL','earR','mouth','jaw','teeth'):
            base.layers[key]=fallback.layers[key]
        for mode in wear: mode.layers.pop('head',None)
    missing=set(source)-set(base.layers)-set(wear[0].layers)-{'hip'}
    if missing: raise ValueError('Unbuilt campaign parts: '+str(missing))
    # The biggest hideable pieces are shared. Only distinct surfaces are
    # duplicated between the relative campaign and reference outfits.
    shared=set(('crupper','flapL','flapR'))
    yield base,'both',None
    yield wear[0],'both',shared
    for i,mode in enumerate(wear):
        yield mode,('royal' if i else 'story'),set(mode.layers)-shared
