# Next content direction: environments and inhabitants

The owner redirected the next pass toward new places and peoples. The earlier
88-crop boundaries/restoration/commissions proposal is deferred. The recommendation
is now **three environment-led tranches**, each combining a genuinely different
landscape, local communities, exploration and a reason to settle or trade.
These are design proposals, not implemented biomes or an approved sprite batch.

The earlier review over-weighted unused terrain crops. New environments can reuse
already-integrated natural art; new topology, resource placement and explicit
local rules distinguish the biome. The unused actor families provide room for
new inhabitants. A fresh visual sheet inspected 154 neutral/tool matrix entries.
Six unused neutral base bodies are verified as distinct native 12×12 crops,
disjoint from the earlier 88; their IDs/hashes are in
`sprite-selections/environment-inhabitants-concepts.json`. The working people
names below are authored ROAG concepts, not confirmed publisher species names.
Profession columns are static variants, not established animation frames.

## 1. Sunlands and oasis peoples

**Landscape:** a new arid region with broad dry ground, rocky outcrops, sparse
cacti and isolated spring-fed palm oases. Fertile pockets and routes between them
should shape settlement, instead of generating an ordinary Plains map in yellow.
Guarantee a usable founding pocket and reachable food/access prerequisites.

**Inhabitants:** working concepts Sunfolk (r29-c104, tall broad-headed silhouette)
and Dunefolk (r10-c104, smaller pale silhouette). Discover inhabited oasis hamlets,
meet travelling groups, then welcome individual residents through actual housing
and arrival routes. Their names, traits, relationships and preferred shared spaces
can make communities distinct without assigning compulsory jobs by body type.

**New play:** establish an oasis settlement, connect a distant inhabited spring,
and sustain a caravan route. A real locality rule for farming around water would
make this biome distinct. Current farm support is a bounded production benefit,
not a complete water/fertility restriction: an arid farming rule would be new work.
Reuse the existing Cistern/paid waterworks and freight accounting where suitable;
keep eligibility clear and the initial settlement viable before optional unlocks.

**Art basis:** existing `atlas-desert`, `habitat-cactus`, both palm variants,
ground/rock/water art and native animals can support the environment. Those art
bindings are already integrated; the two proposed neutral inhabitant bodies are
unused. Further fauna candidates need their own identity review.

## 2. Emberlands and ash peoples

**Landscape:** cooled basalt shelves, broken volcanic ground, sparse surviving
vegetation and sheltered habitable pockets. Accessible mineral districts paired
with scarce farmland would create a strong trade destination. This is a proposed
new environment, beyond the current Highlands and Caverns.

**Inhabitants:** Emberkin (r06-c104, compact red horned-looking silhouette) and
Cinderwings (r19-c104, red figure with broad side projections). Their presentation
is distinct from the already-integrated Imp body at r20-c104. Names and apparent
wings are proposed casting; they do not establish flight or fire immunity.

**New play:** explore an inhabited caldera, support an isolated community, and
connect mineral production to food-growing towns. Ember settlements should have
resident life and local stories, not exist solely as another forge placement.
Existing industry/trade can support the supply loop; any new surface mineral
eligibility requires explicit accounting and rules rather than a visual reskin.

**Art basis:** reuse the integrated `atlas-volcano`, rock/grit/ground, mining and
existing effect art. Start with coherent cooled terrain. If active vents/lava are
included, they need explicit safe routes, hazard warnings, save state and incident
consent. Lava must not be treated as ordinary blue-water terrain with a red tint:
that would incorrectly allow fishing, washing or ferry use. Heat/damage immunity
must not be inferred from an inhabitant's colour.

## 3. Tidal Isles and coastal peoples

**Landscape:** an archipelago of separate inhabited islands, sheltered lagoons,
channels and wooded coastal margins. Multiple useful islands and real inter-island
access distinguish this from the existing broad Salt Coast shore or Wetlands map.
Use mangrove-inspired composition where the retained tree/root art is adequate;
true prop-root assemblies need a dedicated visual/socket review before inclusion.

**Inhabitants:** Tidefolk (r12-c104, narrow blue silhouette) and Coilfolk
(r14-c104, cyan figure with a swept/coiled lower outline). These are new authored
community concepts. A water-associated appearance does not automatically confer
swimming, free transport or movement over blocked water.

**New play:** meet island communities, establish a landing, operate an actual
staffed ferry and reconnect isolated settlements. Passenger travel and freight
remain separately accounted for. The starting island needs enough land and
reachable prerequisites to obtain transport; unexplored villagers must never be
stranded by an impossible generated connection. Coastal livelihoods, visits and
regional wildlife encounters give the islands social/ecological content.

**Art basis:** retain existing coast, water, shore-wave, ferry and habitat art.
Regional geography already accepts sea connections, and local passenger ferries
already exist. Archipelago generation, population placement and discoverable
communities still need new authored rules and reachability tests; those features
are not already implemented simply because transport artwork exists.

## Delivery shape and boundaries

Start with **Sunlands plus its inhabitants** as a complete first tranche. It
provides an immediate new destination and distinct communities with a manageable
water/access prototype. Keep each later tranche similarly vertical: environment,
inhabitants, encounters, local settlements, discovery/recruitment and trade links.
Furniture may support their identity later; it is not the centre of this pass.

Extend existing PeopleKind/society/arrival systems with stable new body IDs and
individual records. Existing residents retain identity, bodies and palettes;
resident art does not change to an unrelated species when a job changes. Normal
work/leisure remains available across communities. New optional discovery offers
can introduce places/peoples using the established one-of-three model, with old
pending offers and legacy access preserved explicitly.

New presets/geography need a versioned deterministic generation design. The
current prepared parcel cache encodes four adjoining biomes; adding a regional
environment does not automatically make it a valid adjoining-land choice. Preserve
old saves, generator outputs, construction history, fixed ticks and both-mode
rules. Compare authoritative replays and small local/regional browser benchmarks
before/after an approved implementation; do not add independent simulation engines
or per-sprite global scans as a shortcut.

## Research and verification

The [NPS oasis account](https://www.nps.gov/jotr/learn/nature/faults.htm) relates
local geology, spring water and oasis wildlife; this informs a water-centred arid
region. [USGS primary-succession research](https://www.usgs.gov/news/volcano-watch-lava-flow-forest-primary-succession)
describes barren lava surfaces and surviving vegetation refuges, informing cooled
shelves and inhabited pockets. [NOAA's mangrove overview](https://oceanservice.noaa.gov/facts/mangroves.html)
identifies intertidal vegetation and prop roots, informing coastal habitat layout.
These ecological sources inspire design; the proposed species and gameplay rules
are fictional and are not claims of existing engine behaviour.

All six base-body candidates are currently Settlement-unbound, native 12×12 and
unique by both actual source RGBA and foreground mask. Runtime/source assets,
accepted selections and README files remain unchanged. This is a proposal pass;
model, browser and performance tests were not rerun because game code is unchanged.
