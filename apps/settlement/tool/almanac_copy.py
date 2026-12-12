"""Player-facing names for Settlement's individual pictures."""
import json
import re

# These are in-world terms for assets intentionally repurposed from the source art.
FAMILIES = {
    'boundary': ('Boundary masonry', 'Builders fit this piece into the walls and gatehouses that mark the town’s edge.'),
    'district': ('Town-quarter detail', 'A detail recorded while walking through a settled quarter.'),
    'food': ('Pantry provisions', 'Cooks lay these out in pantries and on serving tables. Look to the staffed kitchen for prepared meals.'),
    'life': ('Household keepsake', 'A small detail of the objects, rooms and customs that give a household its character.'),
    'craft': ('Guildwork', 'An example of a local maker’s work. Craftspeople also make goods to order at connected workshops.'),
    'home': ('Household furnishing', 'A familiar finish or fitting from a furnished room.'),
    'textile': ('Woven household cloth', 'Weavers supply cloth for the town’s rooms and dress.'),
    'mine': ('Mine-yard fitting', 'Mine crews use fittings like this along the approach to underground works.'),
    'civic': ('Civic landmark', 'Residents recognise this feature from the public places where the town gathers.'),
    'ruin': ('Remnant of the old settlement', 'An old fragment preserved at a ruin or incorporated into its restoration.'),
    'water': ('Waterworks fitting', 'Water crews use fittings like this to store and channel water.'),
    'region': ('Regional landmark', 'A feature travellers may recognise when crossing into a different district.'),
    'journey': ('Traveller’s equipment', 'The kind of object travellers take on a journey or leave behind at a stopping place.'),
    'festival': ('Festival decoration', 'Town workers put decorations like this out when neighbours gather for a celebration.'),
    'specialist': ('Specialist’s bench piece', 'An object from a room where a specialist practises a trade.'),
    'room': ('Room fitting', 'An interior detail seen among the possessions of local households.'),
    'frontier': ('Frontier find', 'Surveyors record features like this while charting the ground beyond settled roads.'),
    'shore': ('Shoreline feature', 'A familiar detail on the wet edge where land meets water.'),
    'badlands': ('Badlands stone', 'Weathering exposes layers and patterns in the rock of the dry country.'),
    'landmark': ('Survey landmark', 'Travellers use features like this to recognise a place on their return.'),
    'performance': ('Music Hall player', 'A player at the Music Hall holds this stance while performing for neighbours.'),
    'work': ('Working resident', 'A resident carries this implement while going about a trade.'),
    'habitat': ('Habitat sighting', 'Field notes record this detail where local wildlife finds food and shelter.'),
    'ferry': ('Ferry crossing', 'A detail from a ferry route. Crossings depend on usable landings and safe water.'),
    'atlas': ('Regional landscape', 'Surveyors use this sign to record the character of the surrounding country.'),
}
PALETTES = {'cream': 'oat cloth', 'teal': 'river blue', 'clay': 'brick red', 'lilac': 'heather dye'}
PEOPLE = {
    'plain': 'Bareheaded villager', 'longhair': 'Long-haired villager',
    'hood': 'Hooded villager', 'cap': 'Capped villager',
    'marsh-snake': 'Marsh snake', 'cave-spider': 'Cave spider',
}
SPECIAL = {
    'winter-grain': ('Last sheaf', 'After Grain Reserves, a cook can put aside an autumn surplus. The first meal stays on the table. Each batch takes one Provision and eight seconds of work.'),
    'winter-crock': ('Harvest Crock', 'One spare meal occupies a kitchen shelf until winter. A cook opens the crock for the first winter guest and serves the second helping on another visit.'),
    'mountain-survey-camp': ('Ridge survey camp', 'One surveyor runs a camp beside rock and marks nearby cuts and retaining works.'),
    'mountain-trail-marker': ('Mountain trail cairn', 'Surveyors mark the route cut through a narrow ridge with small cairns.'),
    'mountain-retaining-wall': ('Pass retaining wall', 'Stone bracing and fences keep the cut open when snow slides or loose rock comes down.'),
    'initiative-oven': ('Fairground hearth', 'Travelling merchants set up their stalls around the fairground hearth.'),
    'initiative-sluice': ('Sluice marker', 'Water crews mark the place where a cistern can draw down into the lower ground.'),
    'initiative-care-case': ('Remedies chest', 'Health workers keep gathered leaves and shore salts here for outbreaks.'),
    'initiative-healing-leaf': ('Woodland remedy leaf', 'Foragers bring these leaves home before winter for health workers to use.'),
    'initiative-pilot-boat': ('Harbour pilot boat', 'Pilots use the boat to guide vessels and signal a safe return in a gale.'),
    'town-silhouette': ('Town roofs on the horizon', 'A skyline of close-set roofs marks a town grown around its roads and market.'),
    'grid': ('Surveyor’s square', 'A square marks the piece of ground the town is surveying.'),
    'resident': ('Villager', 'A resident of one of the town’s households.'),
    'coin': ('Town coin', 'The coin used by towns to buy goods, fund works and pay for research.'),
}
# Pantry and theatre entries are based on the visible shapes in the town art.
PANTRY = {
    17: dict(zip([11, 12, 14, 15, 16, 18, 20, 21, 22, 23],
                 ['Blueberry cluster', 'Purple grape sprig', 'Roasted acorn', 'Sliced orange',
                  'Baked potato', 'Red currant sprig', 'Wheat ear', 'Pink apple',
                  'Field herb', 'Garden carrot'])),
    18: dict(zip([0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 16, 17, 18, 19],
                 ['Open pea pod', 'Golden banana', 'Bunch of dark grapes', 'Plum with leaf',
                  'Garden cucumber', 'Red tomato', 'Mustard greens', 'Leafy cabbage',
                  'Green bulb', 'Red peppers', 'Brown mushrooms', 'Pale mushrooms',
                  'Three seed cakes', 'Roast drumstick', 'Cured cut', 'Slice of red meat',
                  'Strips of cured meat'])),
    19: dict(zip([0, 1, 2, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
                 ['Plated roast', 'Stamped pastry', 'Stack of dark loaves', 'Fruit basket',
                  'Filled bread roll', 'Roast bird', 'Clear broth', 'Steaming supper',
                  'Bowl of dumplings', 'Bowl of thick stew', 'Porridge and spoon',
                  'Bowl of folded greens', 'Marked pickle jar', 'Covered pantry jar'])),
    20: dict(zip(range(1, 20),
                 ['Brown oat cake', 'Seeded roll', 'Scored bread roll', 'Round crusty roll',
                  'Wrapped sweet', 'Twisted bread rings', 'Butter wafers', 'Golden biscuit',
                  'Sugared rings', 'Corded sweet sack', 'Wineglass', 'Spiral sweet',
                  'Dark preserve jar', 'Sealed stoneware jar', 'Covered supper bowl',
                  'Bowl of round fruit', 'Bowl of harvest fruit', 'Bowl with a boxed serving',
                  'Layered supper bowl'])),
}
PLAYERS = dict(zip(
    [108,115,116,119,124,123,122,121,120,125,126,127,128,129,134,133,132,131,
     130,135,136,137,138,139,144,143,148,149,147,142,141,146,145,140,150,151,
     155,156,161,160,164,163,162,157,158,152,153,154,159,169,168,167,166,165],
    ['Short wand', 'Upright baton', 'Raised long pole', 'Pointed implement',
     'Looped prop', 'Square folio', 'Small cup', 'Floor staff', 'Open folio',
     'Raised hand tool', 'Cloth tassel', 'Hanging ribbons', 'Plain-handed turn',
     'Upturned knife prop', 'Flat sign', 'Twin clappers', 'Crossed wands',
     'Outstretched hand', 'Little mallet', 'Curved prop', 'Raised pennant',
     'Shouldered cane', 'Suspended bar', 'Small basket', 'Speaking gesture',
     'Upright knife prop', 'Open-arm flourish', 'Brandished torch', 'Folded banner',
     'Crouched bow', 'Short crooked cane', 'Tall crooked cane', 'Empty-handed bow',
     'Balancing flourish', 'Broad-bladed prop', 'Short bow prop', 'Round shield',
     'Long bow prop', 'Raised paddle', 'Pointing gesture', 'Low baton',
     'Curved baton', 'Paired ribbons', 'Crossed-rods flourish', 'Bent wand',
     'Raised wooden club', 'Shield and baton', 'Shield and ribbons',
     'Sideways baton', 'Grounded pole', 'Handheld pennant', 'Raised large pennant',
     'Banner staff', 'Flourished standard'],
))
LEAF_TERM = re.compile(r'\b(?:R\s*\d+\s*C\s*\d+|v\d+|sprite|tile|candidate|unknown|pictogram|silhouette|humanoid|pixels?|frame|texture)\b', re.I)


def _words(word):
    return re.sub(r'[-_]+', ' ', word).strip().capitalize()


def _records(raw):
    if isinstance(raw, dict):
        if 'id' in raw:
            yield raw
        for value in raw.values():
            yield from _records(value)
    elif isinstance(raw, list):
        for item in raw:
            yield from _records(item)


def _safe_label(label):
    if not isinstance(label, str) or not label:
        return None
    label = label.split(';', 1)[0]
    if LEAF_TERM.search(label) or re.search(r'\d', label):
        return None
    label = re.sub(r'^\s*(?:Green|Yellow|Red|Blue|Cyan|White|Purple|Grey)\s+', '', label)
    if ' / ' in label:
        label = ' '.join(reversed(label.split(' / '))).capitalize()
    return label if 2 < len(label) < 54 else None


def annotate_frames(root, frames):
    names = json.loads((root / 'assets/reference/urizen-names.json').read_text())['matches']
    labels = {}
    for source in sorted((root / 'docs/world-builder/sprite-selections').glob('*.json')):
        for row in _records(json.loads(source.read_text())):
            for field in ('catalogueName', 'name', 'label'):
                label = _safe_label(row.get(field))
                if label and isinstance(row['id'], str):
                    labels[row['id']] = label
    for key, meta in frames.items():
        label, description = describe(key, meta, labels, names)
        meta['almanac'] = [label, description]


def describe(key, meta, labels, names):
    if key in SPECIAL:
        return SPECIAL[key]
    family, _, suffix = key.partition('-')
    default, detail = FAMILIES.get(family, (None, None))
    palette = key.rsplit('-', 1)[-1]
    if palette in PALETTES and family in {'person', 'performance', 'work'}:
        identity = suffix.rsplit('-', 1)[0].removesuffix('-body-v1').removesuffix('-v1')
        if family == 'person':
            label = PEOPLE.get(identity, _words(identity))
            if identity in {'rabbit', 'cat', 'bat', 'marsh-snake', 'cave-spider'}:
                markings = {'cream': 'pale', 'teal': 'blue-grey', 'clay': 'russet', 'lilac': 'dusk-grey'}
                colour = markings[palette]
                return f'{label} with {colour} markings', 'A form recorded by observers in the town’s field book.'
            return f'{label} in {PALETTES[palette]}', 'Dress and bearing observed among residents and visitors. Clothing colours reflect personal dress.'
        if family == 'work':
            return f'{_words(identity)} hand in {PALETTES[palette]}', detail
        prop = PLAYERS.get(int(identity), 'Stage flourish')
        return f'{prop} player in {PALETTES[palette]}', detail
    coordinate = re.fullmatch(r'urizen-onebit-r(\d+)-c(\d+)', meta.get('id', ''))
    natural = re.fullmatch(r'[a-z][a-z-]*', suffix) and family not in {'atlas', 'person'}
    if family == 'round3':
        return _words(suffix), 'An object seen among the shelves, tables and meeting places of the settlement.'
    if coordinate and re.search(r'r\d+-c\d+', suffix):
        selected = labels.get(meta['id'])
        row, col = map(int, coordinate.groups())
        if family == 'food' and col in PANTRY.get(row, {}):
            return PANTRY[row][col], detail
        for source in names.get(f'{col},{row}', []):
            properties = source['properties']
            noun = _safe_label(properties.get('group1'))
            adjective = _safe_label(properties.get('group2'))
            if selected is None and noun and adjective and noun not in {'building', 'cell', 'unknown'}:
                selected = _words(f'{adjective} {noun}')
                break
        return selected or default or 'Settlement detail', detail or 'A feature recorded during an everyday visit to town.'
    if family == 'atlas':
        return _words(suffix), detail
    if re.fullmatch(r'road\d+', key):
        return 'Dirt lane', 'The town’s dirt paths join nearby homes, fields and places of work at crossings and bends.'
    if re.fullmatch(r'cottage\d+', key):
        return 'Timber cottage', 'Families live in these cottages beside the town’s connected lanes.'
    if re.fullmatch(r'grass\d+', key):
        return 'Meadow grass', 'A low cover of grasses on open ground where residents may build.'
    label = _words(suffix if natural and family in {'work', 'habitat', 'signet'} else key)
    if re.search(r'\d', label):
        label = default or 'Settlement detail'
    return label, detail or 'A sight recorded by residents in the settlement’s book of local places and everyday things.'
