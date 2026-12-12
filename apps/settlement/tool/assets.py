#!/usr/bin/env python3
"""Export the small, verified settlement set without changing source artwork."""
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / 'tools'))
from asset_catalog import Png, encode_rgba_png
from almanac_copy import annotate_frames

APP = ROOT / 'apps/settlement'
SOURCE = 'assets/urizen/urizen_onebit_tileset__v2d0.png'
SIGNETS = {
    'signet-seed-casket': (25, 42),
    'signet-loom-weight': (24, 29),
    'signet-care-cup': (25, 43),
    'signet-pilot-tally': (25, 39),
    'signet-guest': (44, 7),
    'signet-granary': (43, 8),
    'signet-grove': (44, 1),
    'signet-ward': (47, 34),
    'signet-tide': (43, 9),
    'signet-archive': (14, 35),
    'signet-ferry-writ': (14, 34),
    'signet-sluice-key': (45, 12),
    'signet-merchant-ledger': (42, 9),
}
LETTER_ART = {
    'initiative-oven': (3, 14),
    'initiative-sluice': (3, 56),
    'initiative-healing-leaf': (6, 41),
    'initiative-care-case': (9, 60),
    'initiative-pilot-boat': (24, 32),
}
FRAMES = {
    'mountain-survey-camp': (6, 64),
    'mountain-trail-marker': (6, 56),
    'mountain-retaining-wall': (25, 38),
    'field-clinic': (6, 54),
    'council-house': (6, 62),
    'district-r33-c007': (33, 7),
    'district-r33-c008': (33, 8),
    'district-r33-c009': (33, 9),
    'district-r33-c010': (33, 10),
    'district-r33-c011': (33, 11),
    'district-r33-c012': (33, 12),
    'district-r33-c018': (33, 18),
    'district-r33-c019': (33, 19),
    'district-r33-c020': (33, 20),
    'district-r01-c013': (1, 13),
    'district-r01-c014': (1, 14),
    'district-r01-c015': (1, 15),
    'district-r01-c016': (1, 16),
    'district-r01-c017': (1, 17),
    'district-r03-c015': (3, 15),
    'district-r03-c019': (3, 19),
    'district-r03-c020': (3, 20),
    'district-r04-c005': (4, 5),
    'district-r04-c006': (4, 6),
    'district-r04-c007': (4, 7),
    'district-r38-c000': (38, 0),
    'district-r38-c001': (38, 1),
    'district-r38-c002': (38, 2),
    'district-r38-c003': (38, 3),
    'district-r38-c004': (38, 4),
    'district-r38-c005': (38, 5),
    'district-r38-c006': (38, 6),
    'district-r38-c007': (38, 7),
    'district-r38-c008': (38, 8),
    'district-r38-c009': (38, 9),
    'district-r39-c000': (39, 0),
    'district-r39-c001': (39, 1),
    'district-r39-c002': (39, 2),
    'district-r39-c003': (39, 3),
    'district-r39-c004': (39, 4),
    'district-r40-c001': (40, 1),
    'district-r40-c003': (40, 3),
    'district-r40-c005': (40, 5),
    'district-r05-c012': (5, 12),
    'district-r06-c001': (6, 1),
    'district-r48-c000': (48, 0),
    'district-r48-c001': (48, 1),
    'district-r48-c002': (48, 2),
    'district-r48-c003': (48, 3),
    'district-r48-c004': (48, 4),
    'district-r48-c005': (48, 5),
    'district-r48-c006': (48, 6),
    'district-r48-c008': (48, 8),
    'district-r25-c027': (25, 27),
    'district-r25-c040': (25, 40),
    'district-r25-c041': (25, 41),
    'district-r23-c026': (23, 26),
    'district-r23-c027': (23, 27),
    'district-r23-c028': (23, 28),
    'district-r35-c005': (35, 5),
    'district-r35-c006': (35, 6),
    'district-r35-c015': (35, 15),
    'district-r35-c021': (35, 21),
    'district-r29-c009': (29, 9),
    'district-r29-c010': (29, 10),
    'life-r08-c023': (8, 23),
    'life-r08-c024': (8, 24),
    'life-r09-c023': (9, 23),
    'life-r09-c024': (9, 24),
    'life-r10-c023': (10, 23),
    'life-r10-c024': (10, 24),
    'life-r15-c012': (15, 12),
    'life-r15-c013': (15, 13),
    'life-r15-c014': (15, 14),
    'life-r21-c043': (21, 43),
    'life-r21-c044': (21, 44),
    'life-r21-c045': (21, 45),
    'life-r21-c046': (21, 46),
    'life-r21-c047': (21, 47),
    'life-r21-c048': (21, 48),
    'life-r21-c049': (21, 49),
    'life-r21-c050': (21, 50),
    'life-r21-c003': (21, 3),
    'life-r21-c004': (21, 4),
    'life-r21-c006': (21, 6),
    'life-r21-c008': (21, 8),
    'life-r21-c009': (21, 9),
    'life-r21-c010': (21, 10),
    'life-r21-c011': (21, 11),
    'life-r21-c012': (21, 12),
    'life-r21-c014': (21, 14),
    'life-r21-c015': (21, 15),
    'life-r21-c017': (21, 17),
    'life-r20-c026': (20, 26),
    'life-r20-c027': (20, 27),
    'life-r22-c028': (22, 28),
    'life-r22-c029': (22, 29),
    'life-r22-c030': (22, 30),
    'life-r01-c046': (1, 46),
    'life-r02-c046': (2, 46),
    'life-r03-c046': (3, 46),
    'life-r01-c047': (1, 47),
    'life-r02-c047': (2, 47),
    'life-r03-c047': (3, 47),
    'life-r01-c048': (1, 48),
    'life-r02-c048': (2, 48),
    'life-r03-c048': (3, 48),
    'life-r01-c049': (1, 49),
    'life-r02-c049': (2, 49),
    'life-r03-c049': (3, 49),
    'life-r01-c050': (1, 50),
    'life-r02-c050': (2, 50),
    'life-r03-c050': (3, 50),
    'life-r02-c022': (2, 22),
    'life-r02-c023': (2, 23),
    'life-r02-c024': (2, 24),
    'life-r03-c022': (3, 22),
    'life-r03-c023': (3, 23),
    'life-r03-c024': (3, 24),
    'life-r04-c022': (4, 22),
    'life-r04-c023': (4, 23),
    'life-r04-c024': (4, 24),
    'boundary-r00-c026': (0, 26),
    'boundary-r00-c027': (0, 27),
    'boundary-r00-c028': (0, 28),
    'boundary-r00-c029': (0, 29),
    'boundary-r00-c030': (0, 30),
    'boundary-r00-c031': (0, 31),
    'boundary-r00-c032': (0, 32),
    'boundary-r00-c033': (0, 33),
    'boundary-r00-c034': (0, 34),
    'boundary-r00-c035': (0, 35),
    'boundary-r01-c002': (1, 2),
    'boundary-r01-c003': (1, 3),
    'boundary-r01-c006': (1, 6),
    'boundary-r01-c007': (1, 7),
    'boundary-r01-c009': (1, 9),
    'boundary-r01-c010': (1, 10),
    'boundary-r01-c011': (1, 11),
    'boundary-r01-c012': (1, 12),
    'boundary-r02-c019': (2, 19),
    'boundary-r02-c020': (2, 20),
    'boundary-r02-c026': (2, 26),
    'boundary-r02-c027': (2, 27),
    'boundary-r05-c026': (5, 26),
    'boundary-r05-c028': (5, 28),
    'boundary-r05-c029': (5, 29),
    'boundary-r40-c006': (40, 6),
    'boundary-r40-c007': (40, 7),
    'boundary-r40-c009': (40, 9),
    'ruin-r00-c000': (0, 0),
    'ruin-r00-c001': (0, 1),
    'ruin-r00-c002': (0, 2),
    'ruin-r00-c003': (0, 3),
    'ruin-r00-c004': (0, 4),
    'ruin-r00-c005': (0, 5),
    'ruin-r00-c006': (0, 6),
    'ruin-r00-c007': (0, 7),
    'ruin-r00-c008': (0, 8),
    'ruin-r00-c009': (0, 9),
    'ruin-r00-c010': (0, 10),
    'ruin-r00-c024': (0, 24),
    'ruin-r02-c000': (2, 0),
    'ruin-r02-c001': (2, 1),
    'ruin-r02-c002': (2, 2),
    'ruin-r02-c003': (2, 3),
    'ruin-r02-c004': (2, 4),
    'ruin-r02-c005': (2, 5),
    'ruin-r02-c006': (2, 6),
    'ruin-r02-c007': (2, 7),
    'ruin-r03-c007': (3, 7),
    'ruin-r03-c008': (3, 8),
    'ruin-r03-c009': (3, 9),
    'ruin-r03-c010': (3, 10),
    'ruin-r03-c011': (3, 11),
    'ruin-r03-c012': (3, 12),
    'ruin-r03-c013': (3, 13),
    'ruin-r39-c005': (39, 5),
    'ruin-r39-c007': (39, 7),
    'ruin-r39-c008': (39, 8),
    'craft-r04-c034': (4, 34),
    'craft-r04-c035': (4, 35),
    'craft-r04-c036': (4, 36),
    'craft-r04-c037': (4, 37),
    'craft-r04-c038': (4, 38),
    'craft-r04-c039': (4, 39),
    'craft-r04-c040': (4, 40),
    'craft-r04-c041': (4, 41),
    'craft-r04-c042': (4, 42),
    'craft-r04-c043': (4, 43),
    'craft-r04-c044': (4, 44),
    'craft-r04-c045': (4, 45),
    'craft-r04-c046': (4, 46),
    'craft-r04-c047': (4, 47),
    'craft-r23-c000': (23, 0),
    'craft-r23-c001': (23, 1),
    'craft-r23-c003': (23, 3),
    'craft-r23-c004': (23, 4),
    'craft-r23-c005': (23, 5),
    'craft-r23-c006': (23, 6),
    'craft-r23-c007': (23, 7),
    'craft-r43-c002': (43, 2),
    'craft-r43-c003': (43, 3),
    'craft-r43-c004': (43, 4),
    'craft-r43-c005': (43, 5),
    'craft-r43-c011': (43, 11),
    'craft-r43-c012': (43, 12),
    'craft-r43-c013': (43, 13),
    'craft-r43-c014': (43, 14),
    'craft-r44-c013': (44, 13),

    'journey-r29-c031': (29, 31),
    'journey-r29-c032': (29, 32),
    'journey-r24-c030': (24, 30),
    'journey-r24-c031': (24, 31),
    'journey-r37-c001': (37, 1),
    'journey-r14-c028': (14, 28),
    'journey-r14-c029': (14, 29),
    'journey-r14-c030': (14, 30),
    'journey-r14-c031': (14, 31),
    'journey-r14-c037': (14, 37),
    'journey-r14-c038': (14, 38),
    'journey-r23-c029': (23, 29),
    'journey-r23-c030': (23, 30),
    'journey-r23-c031': (23, 31),
    'journey-r23-c032': (23, 32),
    'journey-r23-c033': (23, 33),
    'journey-r23-c034': (23, 34),
    'journey-r19-c029': (19, 29),
    'journey-r19-c030': (19, 30),
    'journey-r19-c031': (19, 31),
    'journey-r19-c032': (19, 32),
    'journey-r22-c026': (22, 26),
    'journey-r22-c027': (22, 27),

    'home-r03-c000': (3, 0),
    'home-r03-c001': (3, 1),
    'home-r03-c002': (3, 2),
    'home-r03-c003': (3, 3),
    'home-r03-c004': (3, 4),
    'home-r03-c005': (3, 5),
    'home-r03-c006': (3, 6),
    'home-r03-c016': (3, 16),
    'home-r03-c017': (3, 17),
    'home-r03-c018': (3, 18),
    'home-r04-c001': (4, 1),
    'home-r04-c002': (4, 2),
    'home-r04-c003': (4, 3),
    'home-r04-c008': (4, 8),
    'home-r04-c009': (4, 9),
    'home-r04-c013': (4, 13),
    'home-r04-c014': (4, 14),
    'home-r04-c015': (4, 15),
    'home-r01-c000': (1, 0),
    'home-r01-c001': (1, 1),
    'home-r01-c004': (1, 4),
    'home-r01-c005': (1, 5),
    'home-r05-c008': (5, 8),
    'home-r35-c000': (35, 0),
    'home-r35-c001': (35, 1),
    'home-r35-c002': (35, 2),
    'home-r35-c003': (35, 3),
    'home-r35-c004': (35, 4),
    'home-r35-c007': (35, 7),
    'home-r35-c008': (35, 8),
    'home-r35-c009': (35, 9),
    'home-r35-c010': (35, 10),
    'home-r35-c011': (35, 11),
    'home-r35-c012': (35, 12),
    'home-r35-c013': (35, 13),
    'home-r35-c014': (35, 14),
    'home-r35-c017': (35, 17),
    'home-r35-c019': (35, 19),
    'home-r35-c020': (35, 20),
    'home-r36-c018': (36, 18),

    'water-r06-c002': (6, 2),
    'water-r06-c003': (6, 3),
    'water-r06-c004': (6, 4),
    'water-r06-c005': (6, 5),
    'water-r06-c006': (6, 6),
    'water-r06-c007': (6, 7),
    'water-r06-c008': (6, 8),
    'water-r06-c009': (6, 9),
    'water-r06-c010': (6, 10),
    'water-r06-c011': (6, 11),
    'water-r06-c012': (6, 12),
    'water-r06-c013': (6, 13),
    'water-r06-c014': (6, 14),
    'water-r06-c015': (6, 15),
    'water-r06-c016': (6, 16),
    'water-r06-c017': (6, 17),
    'water-r06-c018': (6, 18),
    'water-r06-c019': (6, 19),
    'water-r06-c020': (6, 20),
    'water-r07-c000': (7, 0),
    'water-r07-c001': (7, 1),
    'water-r07-c002': (7, 2),
    'water-r32-c000': (32, 0),
    'water-r32-c001': (32, 1),
    'water-r32-c002': (32, 2),
    'water-r32-c003': (32, 3),
    'water-r32-c004': (32, 4),
    'water-r32-c005': (32, 5),
    'water-r32-c006': (32, 6),
    'water-r32-c007': (32, 7),

    'textile-r26-c006': (26, 6),
    'textile-r26-c007': (26, 7),
    'textile-r26-c008': (26, 8),
    'textile-r26-c009': (26, 9),
    'textile-r26-c010': (26, 10),
    'textile-r26-c011': (26, 11),
    'textile-r26-c012': (26, 12),
    'textile-r26-c013': (26, 13),
    'textile-r26-c014': (26, 14),
    'textile-r26-c015': (26, 15),
    'textile-r26-c016': (26, 16),
    'textile-r26-c017': (26, 17),
    'textile-r26-c018': (26, 18),
    'textile-r26-c019': (26, 19),
    'textile-r26-c020': (26, 20),
    'textile-r27-c000': (27, 0),
    'textile-r27-c001': (27, 1),
    'textile-r27-c002': (27, 2),
    'textile-r27-c003': (27, 3),
    'textile-r27-c004': (27, 4),
    'textile-r27-c005': (27, 5),
    'textile-r27-c006': (27, 6),
    'textile-r27-c007': (27, 7),
    'textile-r27-c008': (27, 8),
    'textile-r27-c009': (27, 9),
    'textile-r27-c010': (27, 10),
    'textile-r27-c011': (27, 11),
    'textile-r28-c001': (28, 1),
    'textile-r28-c002': (28, 2),
    'textile-r28-c003': (28, 3),
    'textile-r29-c006': (29, 6),
    'textile-r29-c007': (29, 7),
    'textile-r19-c033': (19, 33),
    'textile-r47-c005': (47, 5),

    'mine-r02-c052': (2, 52),
    'mine-r02-c053': (2, 53),
    'mine-r02-c054': (2, 54),
    'mine-r02-c055': (2, 55),
    'mine-r02-c056': (2, 56),
    'mine-r02-c057': (2, 57),
    'mine-r02-c058': (2, 58),
    'mine-r02-c059': (2, 59),
    'mine-r02-c060': (2, 60),
    'mine-r02-c061': (2, 61),
    'mine-r02-c062': (2, 62),
    'mine-r02-c063': (2, 63),
    'mine-r02-c064': (2, 64),
    'mine-r02-c065': (2, 65),
    'mine-r02-c066': (2, 66),
    'mine-r02-c067': (2, 67),
    'mine-r02-c068': (2, 68),
    'mine-r02-c069': (2, 69),
    'mine-r13-c000': (13, 0),
    'mine-r13-c001': (13, 1),
    'mine-r13-c002': (13, 2),
    'mine-r13-c003': (13, 3),
    'mine-r00-c011': (0, 11),
    'mine-r00-c012': (0, 12),
    'mine-r00-c013': (0, 13),
    'mine-r00-c014': (0, 14),
    'mine-r00-c015': (0, 15),
    'mine-r05-c004': (5, 4),
    'mine-r05-c005': (5, 5),
    'mine-r05-c006': (5, 6),
    'mine-r05-c007': (5, 7),
    'mine-r05-c010': (5, 10),
    'mine-r05-c011': (5, 11),
    'mine-r01-c054': (1, 54),

    'region-r05-c002': (5, 2),
    'region-r05-c009': (5, 9),
    'region-r05-c014': (5, 14),
    'region-r05-c017': (5, 17),
    'region-r05-c018': (5, 18),
    'region-r05-c019': (5, 19),
    'region-r05-c020': (5, 20),
    'badlands-layered-face': (1, 19),
    'badlands-broken-face': (1, 20),
    'badlands-low-ledge': (4, 10),
    'badlands-pale-bands': (0, 79),
    'badlands-pale-patches': (0, 80),
    'badlands-crossed-wash': (6, 0),
    'badlands-granular-wash': (1, 60),
    'badlands-angular-silt': (1, 57),
    'badlands-broken-silt': (1, 58),
    'badlands-diagonal-slab': (17, 26),
    'badlands-angular-slab': (17, 28),
    'badlands-two-mark-slab': (17, 35),
    'region-r34-c000': (34, 0),
    'region-r34-c001': (34, 1),
    'region-r34-c002': (34, 2),
    'region-r34-c003': (34, 3),
    'region-r34-c004': (34, 4),
    'region-r34-c005': (34, 5),
    'region-r34-c006': (34, 6),
    'region-r34-c007': (34, 7),
    'region-r34-c010': (34, 10),
    'region-r34-c014': (34, 14),
    'region-r34-c015': (34, 15),
    'region-r34-c017': (34, 17),
    'region-r34-c019': (34, 19),
    'region-r12-c000': (12, 0),
    'region-r12-c002': (12, 2),
    'region-r12-c003': (12, 3),
    'region-r12-c004': (12, 4),
    'region-r12-c005': (12, 5),

    'frontier-r09-c009': (9, 9),
    'frontier-r09-c013': (9, 13),
    'frontier-r09-c020': (9, 20),
    'frontier-r10-c000': (10, 0),
    'frontier-r14-c012': (14, 12),
    'frontier-r14-c014': (14, 14),
    'frontier-r14-c024': (14, 24),
    'frontier-r15-c000': (15, 0),
    'frontier-r15-c005': (15, 5),
    'frontier-r15-c009': (15, 9),
    'frontier-r15-c010': (15, 10),
    'frontier-r15-c011': (15, 11),
    'frontier-r33-c016': (33, 16),
    'frontier-r33-c017': (33, 17),

    'specialist-r04-c026': (4, 26),
    'specialist-r04-c027': (4, 27),
    'specialist-r04-c028': (4, 28),
    'specialist-r04-c029': (4, 29),
    'specialist-r04-c030': (4, 30),
    'specialist-r04-c031': (4, 31),
    'specialist-r04-c032': (4, 32),
    'specialist-r04-c033': (4, 33),
    'specialist-r13-c029': (13, 29),
    'specialist-r14-c032': (14, 32),
    'specialist-r22-c000': (22, 0),
    'specialist-r22-c001': (22, 1),
    'specialist-r22-c002': (22, 2),
    'specialist-r22-c003': (22, 3),
    'specialist-r22-c004': (22, 4),
    'specialist-r22-c005': (22, 5),
    'specialist-r22-c006': (22, 6),

    'food-r17-c011': (17, 11),
    'food-r17-c012': (17, 12),
    'food-r17-c014': (17, 14),
    'food-r17-c015': (17, 15),
    'food-r17-c016': (17, 16),
    'food-r17-c018': (17, 18),
    'food-r17-c020': (17, 20),
    'food-r17-c021': (17, 21),
    'food-r17-c022': (17, 22),
    'food-r17-c023': (17, 23),
    'food-r18-c000': (18, 0),
    'food-r18-c001': (18, 1),
    'food-r18-c002': (18, 2),
    'food-r18-c003': (18, 3),
    'food-r18-c004': (18, 4),
    'food-r18-c005': (18, 5),
    'food-r18-c006': (18, 6),
    'food-r18-c007': (18, 7),
    'food-r18-c008': (18, 8),
    'food-r18-c010': (18, 10),
    'food-r18-c011': (18, 11),
    'food-r18-c012': (18, 12),
    'food-r18-c013': (18, 13),
    'food-r18-c016': (18, 16),
    'food-r18-c017': (18, 17),
    'food-r18-c018': (18, 18),
    'food-r18-c019': (18, 19),
    'food-r19-c000': (19, 0),
    'food-r19-c001': (19, 1),
    'food-r19-c002': (19, 2),
    'food-r19-c006': (19, 6),
    'food-r19-c007': (19, 7),
    'food-r19-c008': (19, 8),
    'food-r19-c009': (19, 9),
    'food-r19-c010': (19, 10),
    'food-r19-c011': (19, 11),
    'food-r19-c012': (19, 12),
    'food-r19-c013': (19, 13),
    'food-r19-c014': (19, 14),
    'food-r19-c015': (19, 15),
    'food-r19-c016': (19, 16),
    'food-r20-c001': (20, 1),
    'food-r20-c002': (20, 2),
    'food-r20-c003': (20, 3),
    'food-r20-c004': (20, 4),
    'food-r20-c005': (20, 5),
    'food-r20-c006': (20, 6),
    'food-r20-c007': (20, 7),
    'food-r20-c008': (20, 8),
    'food-r20-c009': (20, 9),
    'food-r20-c010': (20, 10),
    'food-r20-c011': (20, 11),
    'food-r20-c012': (20, 12),
    'food-r20-c013': (20, 13),
    'food-r20-c014': (20, 14),
    'food-r20-c015': (20, 15),
    'food-r20-c016': (20, 16),
    'food-r20-c017': (20, 17),
    'food-r20-c018': (20, 18),
    'food-r20-c019': (20, 19),

    'festival-r28-c027': (28, 27),
    'festival-r26-c026': (26, 26),
    'festival-r26-c027': (26, 27),
    'festival-r26-c028': (26, 28),
    'festival-r27-c026': (27, 26),
    'festival-r27-c027': (27, 27),
    'festival-r27-c028': (27, 28),
    'festival-r27-c029': (27, 29),
    'festival-r27-c032': (27, 32),
    'festival-r28-c026': (28, 26),
    'festival-r46-c026': (46, 26),
    'festival-r46-c027': (46, 27),
    'festival-r46-c028': (46, 28),
    'festival-r46-c029': (46, 29),
    'festival-r46-c030': (46, 30),
    'festival-r46-c031': (46, 31),
    'festival-r46-c032': (46, 32),
    'festival-r46-c033': (46, 33),
    'festival-r46-c034': (46, 34),
    'festival-r46-c035': (46, 35),
    'festival-r46-c036': (46, 36),
    'festival-r46-c037': (46, 37),

    'windmill-a': (1, 31),
    'windmill-b': (1, 32),
    'civic-detail-r24-c026': (24, 26),
    'civic-detail-r24-c027': (24, 27),
    'civic-detail-r24-c028': (24, 28),
    'civic-detail-r26-c029': (26, 29),
    'civic-detail-r26-c030': (26, 30),
    'civic-detail-r26-c031': (26, 31),
    'civic-detail-r26-c032': (26, 32),
    'civic-detail-r26-c048': (26, 48),
    'civic-detail-r26-c049': (26, 49),
    'civic-detail-r29-c026': (29, 26),
    'civic-detail-r29-c027': (29, 27),
    'civic-detail-r29-c028': (29, 28),
    'civic-detail-r29-c029': (29, 29),
    'civic-detail-r29-c030': (29, 30),
    'civic-detail-r29-c033': (29, 33),
    'civic-detail-r29-c034': (29, 34),

    'atlas-desert': (34, 18),
    'atlas-hills': (34, 13),
    'atlas-plains': (34, 12),
    'atlas-camp': (33, 23),
    'atlas-tent': (33, 24),
    'atlas-volcano': (34, 16),

    'winter-grain': (24, 2), 'winter-crock': (9, 71),
    'inn-cheese': (17, 7),
    'inn-meat': (17, 1),
    'inn-egg': (17, 8),
    'inn-acorn': (17, 13),
    'inn-shrimp': (18, 14),
    'inn-banana': (17, 19),
    'inn-soup': (19, 3),
    'inn-rice': (18, 15),
    'inn-stew': (19, 4),
    'inn-cookie': (19, 5),
    'inn-milk': (20, 0),

    'firehouse': (6,53), 'watchpost': (5,27), 'refuge-gate': (5,30), 'inn': (33,3), 'flame': (42,0), 'rabbit': (16,3),
    'grass0': (5, 15), 'grass1': (5, 16), 'dirt': (5, 1),
    'oak': (8, 1), 'vegetables': (24, 5),
    'spruce': (8, 3), 'regional-monument': (25, 35),
    'stonefolk': (13,104), 'rootkin': (27,104), 'cat': (14,1), 'bat': (14,8), 'mushroom': (10,2),
    'cottage0': (33, 0), 'cottage1': (33, 1),
    'resident': (0, 104),
    'imp': (20, 104), 'djinn': (18, 104),
    'merchant': (0, 198), 'storyteller': (2, 187),
    'season-flowers': (10, 1), 'autumn-leaf': (9, 1),
    'oak-winter': (10, 5), 'visitor-bag': (47, 6), 'visitor-torch': (42, 3),
    'water': (12, 1), 'boulder': (13, 4),
    'bridge-h': (40, 11), 'bridge-v': (40, 10),
    'workshop': (33, 5), 'market': (33, 4), 'hall': (33, 2),
    'court-well': (25, 31), 'court-table': (36, 6), 'court-stool': (36, 5),
    'court-shrub': (10, 4), 'yard-kennel': (24, 9), 'yard-dog': (14, 0),
    'yard-fence': (40, 8), 'yard-gate': (40, 4), 'yard-goat': (16, 10),
    'yard-pig': (16, 2), 'yard-fork': (31, 9), 'yard-nest': (24, 8),
    'yard-chicken': (16, 7),
    'plot-wheat': (24, 0), 'plot-corn': (24, 1), 'plot-cabbage': (24, 7),
    'plot-greens': (24, 6), 'plot-scarecrow': (24, 4), 'plot-watering-can': (31, 12),
    'plot-wheelbarrow': (31, 13), 'plot-button-mushroom': (10, 3),
    'hive-bee': (15, 3), 'forge-anvil': (25, 28), 'forge-boiler': (25, 26),
    'forge-tongs': (31, 2),
    'yard-gravel': (13, 5), 'yard-horse': (16, 0), 'yard-llama': (14, 5),
    'cottage2': (1, 30), 'cottage3': (1, 37), 'cottage4': (33, 6),
    'row-house-left': (1, 28), 'row-house-right': (1, 29),
    'town-silhouette': (2, 29), 'fountain-square': (40, 20),
    'gate-arch': (3, 28), 'gate-sign': (20, 30), 'music-bellhouse': (3, 29),
    'music-harp': (31, 15), 'music-flute': (31, 17), 'music-table': (36, 19),
    'reading-hearth': (42, 1), 'reading-bookcase': (36, 2), 'reading-lantern': (42, 5),
    'fishing-rod': (31, 3), 'shore-crab': (14, 7), 'shore-waterlily': (9, 2),
    'shore-cane': (9, 6), 'shore-willow': (8, 2), 'sea-surface': (41, 9),
    'shore-bend': (41, 0), 'shore-corner': (41, 8), 'wharf-deck': (40, 12),
    'fishing-skiff': (40, 17), 'sailing-ship': (40, 15), 'ship-helm': (40, 14),
    'ship-mast': (40, 16), 'arctic-ground': (34, 8), 'glacier': (34, 9),
    'swamp-ground': (34, 11), 'cave-entrance': (3, 30), 'ruin-column': (3, 27),
    'habitat-duck': (16, 9), 'habitat-rooster': (16, 8), 'habitat-young-rabbit': (16, 4),
    'habitat-cow': (16, 1), 'habitat-hawk': (14, 6), 'habitat-butterfly': (15, 1),
    'habitat-snail': (15, 6), 'habitat-beetle': (15, 8), 'habitat-hippo': (14, 4),
    'habitat-palm-a': (8, 5), 'habitat-palm-b': (8, 6), 'habitat-cactus': (9, 0),
    'habitat-grass-a': (9, 3), 'habitat-grass-c': (9, 5), 'habitat-grass-b': (9, 4),
    'habitat-poplar': (8, 4), 'habitat-tree': (8, 0), 'habitat-leafy-shoot': (9, 11),
    'habitat-clover': (9, 14), 'habitat-forked-shoot': (9, 10),
    'cottage5': (1, 26),
    'cottage6': (1, 27),
    'civic-forum': (2, 36),
    'civic-archive': (2, 38),
    'civic-chapel': (2, 30),
    'civic-dome': (2, 31),
    'civic-stepped': (2, 40),
    'civic-tiered': (2, 39),
    'civic-palace': (2, 32),
    'civic-citadel': (2, 28),
    'civic-column': (3, 26),
    'civic-gate': (3, 31),
    'civic-cross-chapel': (25, 32),
    'civic-star-chapel': (25, 33),
    'civic-memorial': (25, 34),
    'civic-bell': (25, 36),
    'civic-torch': (42, 4),
    'civic-ladder': (40, 0),
    'civic-hatch': (40, 2),
    'ferry-hull': (40, 18),
    'ferry-anchor': (40, 19),
    'ferry-barrel': (36, 12),
    'ferry-crate': (36, 9),
    'coast-rdl': (41, 1),
    'coast-url': (41, 7),
    'coast-udl': (41, 5),
    'coast-wave': (41, 4),
    'coast-urd': (41, 3),
    'coast-ur': (41, 6),
    'coast-dl': (41, 2),
    'ferry-landing': (40, 13),
    'weaver-house': (1, 33), 'carpenter-shop': (2, 37),
    'craft-loom': (20, 33), 'craft-mannequin': (20, 31), 'craft-shears': (31, 6),
    'craft-saw': (31, 11), 'craft-hammer': (31, 5), 'craft-nails': (31, 4),
    'craft-chimney': (25, 30), 'craft-broom': (31, 10), 'craft-hoe': (31, 7),
    'craft-rake': (31, 8), 'craft-sign': (20, 28), 'craft-hanging-sign': (20, 29),
    'craft-shovel': (31, 0), 'craft-pickaxe': (31, 1),
    'room-double-bed': (36, 1), 'room-cabinet': (36, 4), 'room-closet': (36, 13),
    'room-chair-a': (36, 16), 'room-chair-b': (36, 17), 'room-pantry': (36, 7),
    'room-bookcase': (36, 3), 'room-crate-a': (36, 8), 'room-crate-b': (36, 10),
    'room-basket': (36, 20), 'room-cooking-fire': (42, 2), 'room-goblet': (25, 37),
    'room-sofa-left': (36, 21), 'room-sofa-right': (36, 23),
    'room-sofa-middle': (36, 22), 'room-candle': (42, 7),
    'interior-floor': (5, 3), 'interior-wall': (4, 0), 'interior-window': (4, 4),
    'interior-door': (1, 8), 'interior-bed': (36, 0), 'interior-chest': (19, 26),
    'interior-barrel': (36, 11), 'interior-rope': (48, 7), 'interior-stairs': (0, 23),
    'round3-scroll': (14, 26),
    'round3-written-scroll': (14, 27),
    'round3-calendar': (20, 61),
    'round3-flower-sign': (15, 26),
    'round3-small-table': (35, 18),
    'round3-padded-chair': (36, 14),
    'round3-stepped-back-chair': (36, 15),
    'round3-guitar': (31, 16),
    'round3-balalaika': (31, 18),
    'round3-candelabrum': (23, 36),
    'round3-hanging-light': (23, 37),
    'round3-furnished-table': (35, 16),
    'round3-fork': (21, 5),
    'round3-plate': (21, 7),
    'round3-open-chest': (19, 27),
    'round3-full-chest': (19, 28),
    'round3-mug': (21, 0),
    'round3-bowl': (21, 1),
    'round3-bottle': (21, 2),
    'round3-teapot': (21, 13),
    'round3-cooking-pot': (21, 16),
    'produce-mushroom': (17, 0),
    'produce-carrot': (17, 2),
    'produce-apple': (17, 3),
    'produce-cherries': (17, 6),
    'produce-pumpkin': (17, 10),
    'produce-pear': (17, 17),
    'produce-cabbage': (18, 9),
    'produce-strawberry': (17, 24),
    'habitat-wild-grass': (9, 8),
    'habitat-paired-shoots': (9, 7),
    'habitat-flowering-sprig': (9, 12),
    'habitat-broad-leaf': (9, 19),
    'habitat-rounded-shrub': (9, 18),
    'habitat-bent-tree': (9, 17),
    'habitat-leafy-flower': (27, 30),
    'habitat-tall-conifer': (9, 16),
    'habitat-slender-conifer': (9, 15),
    'habitat-young-plant': (27, 31),
    'habitat-red-flower': (27, 34),
    'habitat-violet-flower': (27, 33),
    'habitat-mouse': (14, 3),
    'habitat-dolphin-fish': (14, 15),
    'habitat-turkey': (16, 5),
    'habitat-elephant': (14, 9),
    'habitat-blue-aquatic': (14, 10),
    'habitat-spiny-visitor': (14, 11),
    'habitat-lizard': (14, 13),
    'habitat-hornet': (15, 4),
    'habitat-butterfly-rose': (15, 7),
    'habitat-butterfly-blue': (15, 15),
    'stall-pottery': (47, 1),
    'stall-leather': (47, 0),
    'stall-tools': (47, 2),
    'stall-knife': (31, 14),
    'stall-hide': (23, 2),
    'stall-urn': (47, 3),
    'stall-bucket': (47, 7),
    'stall-pot': (47, 4),
    'landmark-pyramid': (2, 33),
    'landmark-pavilion': (2, 34),
    'landmark-terrace': (2, 35),
    'landmark-fortified-gate': (2, 41),
    'landmark-retreat': (39, 6),
    **{f'road{i}': (11, i) for i in range(13)},
}

WORK_POSES = {'work-hammer': 105, 'work-pick': 106, 'work-spade': 109, 'work-broom': 110, 'work-fork': 111, 'work-vessel': 112, 'work-container': 113, 'work-short-tool': 114, 'work-axe': 117, 'work-rod': 118, 'work-blade': 107, 'performance-108': 108, 'performance-115': 115, 'performance-116': 116, 'performance-119': 119, 'performance-124': 124, 'performance-123': 123, 'performance-122': 122, 'performance-121': 121, 'performance-120': 120, 'performance-125': 125, 'performance-126': 126, 'performance-127': 127, 'performance-128': 128, 'performance-129': 129, 'performance-134': 134, 'performance-133': 133, 'performance-132': 132, 'performance-131': 131, 'performance-130': 130, 'performance-135': 135, 'performance-136': 136, 'performance-137': 137, 'performance-138': 138, 'performance-139': 139, 'performance-144': 144, 'performance-143': 143, 'performance-148': 148, 'performance-149': 149, 'performance-147': 147, 'performance-142': 142, 'performance-141': 141, 'performance-146': 146, 'performance-145': 145, 'performance-140': 140, 'performance-150': 150, 'performance-151': 151, 'performance-155': 155, 'performance-156': 156, 'performance-161': 161, 'performance-160': 160, 'performance-164': 164, 'performance-163': 163, 'performance-162': 162, 'performance-157': 157, 'performance-158': 158, 'performance-152': 152, 'performance-153': 153, 'performance-154': 154, 'performance-159': 159, 'performance-169': 169, 'performance-168': 168, 'performance-167': 167, 'performance-166': 166, 'performance-165': 165}

ICONS = ('hammer', 'grid', 'clear', 'coin')

# four inspected source silhouettes; these are static bodies, not walk frames.
BODIES = {'plain-v1': 0, 'longhair-v1': 1, 'hood-v1': 2, 'cap-v1': 3}
PALETTES = {
    'cream': ('ead9a2', 'a6714e', 'b4ad82', '68523c'),
    'teal': ('87c8bd', 'd6a478', '667e83', '493d3d'),
    'clay': ('dc967a', 'e7bd91', '89765e', '5a4133'),
    'lilac': ('b6bce0', 'ba895f', '777d98', '473e39'),
}


def resident_crop(png, body, palette, col=104):
    row = BODIES[body]
    rect = [1 + col * 13, 1 + row * 13, 12, 12]
    rgba = bytearray(png.crop(rect))
    peak = max(rgba[i] for i in range(0, len(rgba), 4))
    coat, skin, trousers, hair = [bytes.fromhex(c) for c in PALETTES[palette]]
    for pixel in range(144):
        i, x, y = pixel * 4, pixel % 12, pixel // 12
        value = max(rgba[i:i+3])
        if value <= 8:
            rgba[i+3] = 0
            continue
        head_end = 4 if row < 2 else 5
        if y <= head_end:
            # retain the keyed eye/neck gaps; colour only original opaque pixels.
            is_hair = (y <= (1 if row < 2 else 3) or
                       row == 1 and x <= 3 or row == 3 and x >= 8)
            color = hair if is_hair else skin
        elif y >= 10:
            color = trousers
        elif x in (3, 9):
            color = skin
        else:
            color = coat
        rgba[i:i+3] = bytes(round(c * value / peak) for c in color)
    return rect, rgba


LIVING_BODIES = {
    'imp-body-v1': (20, 104), 'djinn-body-v1': (18, 104),
    'merchant-body-v1': (0, 198), 'storyteller-body-v1': (2, 187),
}
LIVING_COLORS = {
    'imp-body-v1': ('da9278','c67c70','d2a073','c48ca3'),
    'djinn-body-v1': ('92c6df','89c9c1','b4a5da','9eb9d5'),
    'merchant-body-v1': ('d5bd83','c9ac77','d7c395','c0ad90'),
    'storyteller-body-v1': ('c3a9d5','adbbd6','c7b4d2','ada5cf'),
}

INCIDENT_BODIES = {'rabbit-body-v1': (16,3)}
INCIDENT_COLORS = {'rabbit-body-v1': ('bbb59b','a8b9a0','c8b38c','b3b3ad')}

ECOLOGY_BODIES = {'stonefolk-body-v1': (13,104), 'rootkin-body-v1': (27,104), 'cat-body-v1': (14,1), 'bat-body-v1': (14,8)}
ECOLOGY_COLORS = {'stonefolk-body-v1': ('a3b6bf','b3bab1','c1afa1','b2a7c3'), 'rootkin-body-v1': ('9fb77d','8fb19c','b3ad70','9baf84'), 'cat-body-v1': ('c6b49b','b3c0a4','c69c82','b9b4ad'), 'bat-body-v1': ('9ca5ba','90aaa9','b19b94','a99bb5')}

CULTURE_BODIES = {
    'wayfarer-body-v1': (21, 104), 'lanternfolk-body-v1': (26, 104),
    'bellkin-body-v1': (22, 104), 'guide-body-v1': (17, 104),
    'librarian-body-v1': (24, 104), 'musician-body-v1': (16, 104),
    'marsh-snake-body-v1': (14, 2), 'cave-spider-body-v1': (15, 2),
}
CULTURE_COLORS = {
    'wayfarer-body-v1': ('ecd095','c6c98a','dfa379','cab9de'),
    'lanternfolk-body-v1': ('eee2bc','c4e0d8','e7c5ab','d0c6eb'),
    'bellkin-body-v1': ('dab886','8fc6b1','e2a786','c7abda'),
    'guide-body-v1': ('ccb07e','90c4bb','dba68e','b1b3dd'),
    'librarian-body-v1': ('f0d699','8dc6ba','d89e8c','cbb8eb'),
    'musician-body-v1': ('e3ba8f','8ec9ac','ebaa90','dcaff1'),
    'marsh-snake-body-v1': ('bfc193','a7bd89','d0a082','b2a8c7'),
    'cave-spider-body-v1': ('c6a691','9cb3aa','ca917e','b9a3cc'),
}
HABITAT_BODIES = {
    'hearthling-body-v1': (15,104), 'mossling-body-v1': (4,104),
    'glenfolk-body-v1': (9,104), 'reedkin-body-v1': (7,104),
    'claykin-body-v1': (5,104), 'burrowfolk-body-v1': (8,104),
    'thistlefolk-body-v1': (28,104), 'ironbound-body-v1': (23,104),
}
HABITAT_COLORS = {name: colors for name, colors in zip(HABITAT_BODIES, [
    ('d2b589','93bea4','d79a82','c5afd1'), ('a5c685','8db5a2','c6b080','a6bad0'),
    ('b8c990','8ebf9c','c9a585','b9acd2'), ('9cc5c2','90bdbb','c9a3a0','b2b4d4'),
    ('d5ac87','94bca6','d29b85','bea9d1'), ('aac38c','88bda1','c8aa85','b0accd'),
    ('c2a3ca','97bdb8','c99bb3','bba8dc'), ('bdc7c6','96b4bf','c1a69c','adaec9'),
])}
FRONTIER_BODIES = {'sunfolk-body-v1':(29,104),'dunefolk-body-v1':(10,104),'emberkin-body-v1':(6,104),'cinderwings-body-v1':(19,104),'tidefolk-body-v1':(12,104),'coilfolk-body-v1':(14,104)}
FRONTIER_COLORS = {body:('e0bf87','9ac4b9','dba38b','bcb1d9') for body in FRONTIER_BODIES}
JOURNEY_BODIES = {'brookkin-body-v1': (11,104), 'cragfolk-body-v1': (25,104), 'rainfolk-body-v1': (30,104), 'fenling-body-v1': (31,104), 'bogkin-body-v1': (32,104), 'saffroncoil-body-v1': (33,104), 'poolkin-body-v1': (34,104), 'driftfolk-body-v1': (35,104), 'sparkfolk-body-v1': (36,104), 'copperfolk-body-v1': (37,104), 'shalekin-body-v1': (38,104), 'antlerkin-body-v1': (39,104), 'duskfolk-body-v1': (40,104), 'lichenfolk-body-v1': (41,104), 'mireling-body-v1': (42,104)}
JOURNEY_COLORS = {body:('c5d9b3','91c3bc','d0a48b','c2b3d7') for body in JOURNEY_BODIES}
LANDSCAPE_BODIES = {'ochrefolk-body-v1': (43,114), 'havenfolk-body-v1': (13,78), 'honeykin-body-v1': (11,78)}
LANDSCAPE_COLORS = {
    'ochrefolk-body-v1': ('e6c68d', 'a7caba', 'e0a684', 'c8b3d5'),
    'havenfolk-body-v1': ('d7ddd0', '9fc9d7', 'd0a88e', 'c8bedf'),
    'honeykin-body-v1': ('e7cb83', 'a9c891', 'd6a17f', 'c7add5'),
}
EXTRA_BODIES = {**JOURNEY_BODIES, **LIVING_BODIES, **INCIDENT_BODIES, **ECOLOGY_BODIES, **CULTURE_BODIES, **HABITAT_BODIES, **FRONTIER_BODIES, **LANDSCAPE_BODIES}
EXTRA_COLORS = {**JOURNEY_COLORS, **LIVING_COLORS, **INCIDENT_COLORS, **ECOLOGY_COLORS, **CULTURE_COLORS, **HABITAT_COLORS, **FRONTIER_COLORS, **LANDSCAPE_COLORS}

def living_crop(png, body, palette):
    row, col = EXTRA_BODIES[body]
    rect = [1+col*13, 1+row*13, 12, 12]
    rgba = bytearray(png.crop(rect))
    peak = max(max(rgba[i:i+3]) for i in range(0,len(rgba),4))
    color = bytes.fromhex(EXTRA_COLORS[body][list(PALETTES).index(palette)])
    for i in range(0,len(rgba),4):
        value=max(rgba[i:i+3])
        if value<=8: rgba[i+3]=0
        else: rgba[i:i+3]=bytes(round(c*value/peak) for c in color)
    return rect, rgba


def resident_atlas(png, living=False, incidents=False, ecology=False, culture=False):
    # bake the existing four-direction outline at 4x; original colour pixels stay intact.
    bodies = [*BODIES, *(LIVING_BODIES if living else {}), *(INCIDENT_BODIES if incidents else {}),
              *(ECOLOGY_BODIES if ecology else {}), *(CULTURE_BODIES if culture else {}), *(HABITAT_BODIES if culture else {}), *(WORK_POSES if culture else {}), *(FRONTIER_BODIES if culture else {}), *(JOURNEY_BODIES if culture else {}), *(LANDSCAPE_BODIES if culture else {})]
    cell, width, height = 52, 416, (len(bodies) + 1) * 52
    atlas = bytearray(width * height * 4)
    frames = []
    for body in bodies:
        for palette in PALETTES:
            _, rgba = (resident_crop(png, 'plain-v1', palette, WORK_POSES[body]) if body in WORK_POSES else
                       living_crop(png, body, palette) if body in EXTRA_BODIES else resident_crop(png, body, palette))
            for mirrored in [False, True]:
                index = len(frames)
                ox, oy = index % 8 * cell, (index // 8 + (1 if index >= 32 else 0)) * cell
                solid = {}
                for y in range(12):
                    for x in range(12):
                        source = (y * 12 + (11-x if mirrored else x)) * 4
                        if not rgba[source+3]: continue
                        for dy in range(4):
                            for dx in range(4):
                                solid[(2+x*4+dx, 2+y*4+dy)] = rgba[source:source+4]
                pixels = {}
                for x, y in solid:
                    for dx, dy in [(-2, 0), (2, 0), (0, -2), (0, 2)]:
                        pixels[(x+dx, y+dy)] = bytes.fromhex('1b2b26ff')
                pixels.update(solid)
                for (x, y), color in pixels.items():
                    at = ((oy+y)*width+ox+x)*4
                    atlas[at:at+4] = color
                frames.append({'body':body,'palette':palette,'mirrored':mirrored,'rect':[ox,oy,cell,cell]})
    for y in range(7):
        for x in range(26):
            if ((x+.5-13)/13)**2+((y+.5-3.5)/3.5)**2 <= 1:
                at=((208+y)*width+x)*4
                atlas[at:at+4]=bytes.fromhex('17291fbf')
    data=encode_rgba_png(width,height,atlas)
    return data, {'file':'images/culture-actors-atlas.png' if culture else 'images/ecology-actors-atlas.png' if ecology else 'images/incident-actors-atlas.png' if incidents else 'images/world-actors-atlas.png' if living else 'images/resident-atlas.png','sha256':hashlib.sha256(data).hexdigest(),
                  'cell':[52,52],'feet':[26,50],'world_scale':(12 if culture else 9)/48,
                  'frames':frames,'shadow':[0,208,26,7],
                  'treatment':'4x nearest-neighbour copies of the same source/palette; two-pixel outline; explicit mirrored copies; procedural shadow'}


def runtime_atlas(native):
    width, x, y, row_height = 512, 1, 1, 0
    rects = {}
    for name, (w, h, _) in sorted(native.items()):
        assert w + 2 <= width
        if x + w + 1 > width:
            x, y, row_height = 1, y + row_height + 2, 0
        rects[name] = [x, y, w, h]
        x += w + 2
        row_height = max(row_height, h)
    height = y + row_height + 1
    rgba = bytearray(width * height * 4)
    for name, (w, h, pixels) in native.items():
        x, y, _, _ = rects[name]
        for row in range(h):
            start = ((y + row) * width + x) * 4
            rgba[start:start + w * 4] = pixels[row * w * 4:(row + 1) * w * 4]
    data = encode_rgba_png(width, height, rgba)
    return data, {'file': 'images/world-props-atlas.png', 'width': width, 'height': height,
                  'padding': 1, 'frames': rects, 'sha256': hashlib.sha256(data).hexdigest()}


def products():
    png = Png(ROOT / SOURCE)
    frames, output, native = {}, {}, {}
    for name, (row, col) in (FRAMES | SIGNETS | LETTER_ART).items():
        rect = [1 + col * 13, 1 + row * 13, 12, 12]
        rgba = bytearray(png.crop(rect))  # validates every exact source rectangle
        for i in range(0, len(rgba), 4):
            if max(rgba[i:i+3]) <= 8:
                rgba[i+3] = 0
        data = encode_rgba_png(12, 12, rgba)
        output[f'assets/images/{name}.png'] = data
        # research icons load in the tech tree with Flutter image assets.
        if name not in SIGNETS and name not in LETTER_ART:
            native[name] = (12, 12, bytes(rgba))
        frames[name] = {
            'id': f'urizen-onebit-r{row:02d}-c{col:03d}',
            'source': SOURCE, 'rect': rect, 'footprint': [1, 1],
            'file': f'images/{name}.png', 'sha256': hashlib.sha256(data).hexdigest(),
        }
    masks = set()
    for body, row in BODIES.items():
        for palette in PALETTES:
            rect, rgba = resident_crop(png, body, palette)
            name = f'person-{body}-{palette}'
            data = encode_rgba_png(12, 12, rgba)
            output[f'assets/images/{name}.png'] = data
            frames[name] = {
                'id': f'urizen-onebit-r{row:02d}-c104', 'source': SOURCE,
                'rect': rect, 'file': f'images/{name}.png',
                'body': body, 'palette': palette, 'feet': [6, 12],
                'render_size': [12, 12], 'animation': 'static; procedural presentation',
                'treatment': 'black-key alpha; semantic hair/skin/coat/trousers palette; original holes and luminance retained',
                'sha256': hashlib.sha256(data).hexdigest(),
            }
            if palette == 'cream':
                mask = bytes(rgba[3::4])
                assert mask not in masks, 'cast contains duplicate silhouettes'
                masks.add(mask)
    for body in EXTRA_BODIES:
        for palette in PALETTES:
            rect, rgba = living_crop(png, body, palette)
            if palette == 'cream':
                mask = bytes(rgba[3::4])
                assert mask not in masks, 'living cast contains duplicate silhouettes'
                masks.add(mask)
            name=f'person-{body}-{palette}'
            data=encode_rgba_png(12,12,rgba)
            output[f'assets/images/{name}.png']=data
            row,col=EXTRA_BODIES[body]
            frames[name]={'id':f'urizen-onebit-r{row:02d}-c{col:03d}', 'source':SOURCE,
                          'rect':rect,'file':f'images/{name}.png','body':body,'palette':palette,
                          'treatment':'source silhouette and luminance retained; semantic living-world palette; static source drawing',
                          'sha256':hashlib.sha256(data).hexdigest()}
    for pose, col in WORK_POSES.items():
        for palette in PALETTES:
            rect, rgba = resident_crop(png, 'plain-v1', palette, col)
            name = f'{pose}-{palette}'
            data = encode_rgba_png(12, 12, rgba)
            output[f'assets/images/{name}.png'] = data
            frames[name] = {'id': f'urizen-onebit-r00-c{col:03d}', 'source': SOURCE,
                            'rect': rect, 'file': f'images/{name}.png', 'body': 'plain-v1',
                            'pose': pose, 'palette': palette, 'render_size': [12, 12],
                            'treatment': ('same semantic resident palette; static theatrical stance, not a new resident identity or animation strip' if pose.startswith('performance-') else 'same semantic resident palette; static work stance, not a new resident identity or animation strip'),
                            'sha256': hashlib.sha256(data).hexdigest()}
    for name in ICONS:
        path = f'assets/godot-node-icons/white/icon_{name}.png'
        image = Png(ROOT / path)
        data = (ROOT / path).read_bytes()
        output[f'assets/images/{name}.png'] = data
        frames[name] = {'source': path, 'rect': [0, 0, image.width, image.height],
                        'file': f'images/{name}.png', 'sha256': hashlib.sha256(data).hexdigest()}
        native[name] = (image.width, image.height, image.crop([0, 0, image.width, image.height]))
    manifest = {'schema': 1, 'source_sha256': hashlib.sha256((ROOT/SOURCE).read_bytes()).hexdigest(),
                'extraction': 'RGB <= 8 keyed transparent; source pixels otherwise retained. Renderer applies semantic tint.',
                'frames': frames,
                'road_masks': {'5': 'road0', '10': 'road2', '12': 'road4', '9': 'road5',
                               '6': 'road6', '3': 'road7', '13': 'road8', '14': 'road9',
                               '7': 'road10', '11': 'road11', '15': 'road12'},
                'derived': 'Masks 0,1,2,4,8: dirt texture clipped to center and real cardinal ports; no fictitious connection.'}
    atlas, definition = runtime_atlas(native)
    output['assets/images/world-props-atlas.png'] = atlas
    manifest['runtime_atlas'] = definition
    atlas, atlas_manifest=resident_atlas(png)
    output['assets/images/resident-atlas.png']=atlas
    manifest['resident_atlas']=atlas_manifest
    world_atlas, world_manifest=resident_atlas(png, living=True)
    output['assets/images/world-actors-atlas.png']=world_atlas
    manifest['world_atlas']=world_manifest
    atlas, definition=resident_atlas(png,living=True,incidents=True)
    output['assets/images/incident-actors-atlas.png']=atlas
    manifest['incident_atlas']=definition
    atlas, definition=resident_atlas(png,living=True,incidents=True,ecology=True)
    output['assets/images/ecology-actors-atlas.png']=atlas
    manifest['ecology_atlas']=definition
    atlas, definition=resident_atlas(png,living=True,incidents=True,ecology=True,culture=True)
    output['assets/images/culture-actors-atlas.png']=atlas
    manifest['culture_atlas']=definition
    manifest['work_poses']={'body':'plain-v1','order':list(WORK_POSES),'columns':list(WORK_POSES.values()), 'presentation_only':True}
    manifest['journey_life']={'version':1,'peoples':{body.removesuffix('-body-v1')+'-v1':body for body in JOURNEY_BODIES},'casting':'authored regional communities; no publisher species claim or hazard/movement immunity','source_animation':'none; existing procedural travel only'}
    manifest['ecology']={'version':1, 'peoples':{'stonefolk-v1':['stonefolk-body-v1'],'rootkin-v1':['rootkin-body-v1']}, 'casting':{'stonefolk':'r13-c104 angular grey figure; authored stone people, no publisher species assertion','rootkin':'r27-c104 branch-crowned green figure; authored plant people, no publisher species assertion','cat':'publisher-labelled cat','bat':'publisher-labelled bat','mushroom':'publisher-labelled toadstool'},'source_animation':'none; existing procedural travel only'}
    manifest['preparedness']={'version':1,'casts':{'firehouse':'factory pictogram, game casting','watchpost':'stockade tower','refuge':'granary canopy plus stockade gate composition','inn':'household miniature, game casting','wildlife':'publisher-labelled rabbit','fire':'static bonfire drawing; procedural intensity, no claimed source animation'},'footprints':{'firehouse':[1,1],'watchpost':[1,1],'refuge':[1,1],'inn':[1,1]}}
    manifest['living_world']={
        'version':1,
        'peoples':{'human-v1':list(BODIES),'imp-v1':['imp-body-v1'],'djinn-v1':['djinn-body-v1']},
        'visitors':{'merchant-v1':'merchant-body-v1','storyteller-v1':'storyteller-body-v1'},
        'entities':'permanent residents retain cottage ownership; visitors are separate temporary actors',
        'presentation':{'winter-tree':'oak-winter is a source dead-tree drawing cast as bare winter branches; terrain stays forest',
                        'merchant-pack':'visitor-bag is shown in the merchant inspector',
                        'story-circle':'visitor-torch is shown in the storyteller inspector'},
        'animation':'no source animation order verified; existing procedural travel and gestures only',
    }
    annotate_frames(ROOT, frames)
    field_notes = {name: {'file': frame['file'], 'almanac': frame.pop('almanac')}
                   for name, frame in frames.items()}
    output['assets/almanac.json'] = (json.dumps(field_notes, ensure_ascii=False, separators=(',', ':'))+'\n').encode()
    output['assets/manifest.json'] = (json.dumps(manifest, indent=2)+'\n').encode()
    output['assets/SourceCodePro-Regular.otf'] = (ROOT/'assets/fonts/SourceCodePro-Regular.otf').read_bytes()
    output['assets/LICENSE-SourceCodePro.md'] = (ROOT/'assets/fonts/LICENSE-SourceCodePro.md').read_bytes()
    output['assets/BigBlue_TerminalPlus.ttf'] = (ROOT/'assets/fonts/BigBlue_TerminalPlus.ttf').read_bytes()
    output['assets/LICENSE-BigBlue-Terminal.txt'] = (ROOT/'assets/fonts/LICENSE-BigBlue-Terminal.txt').read_bytes()
    return output


if __name__ == '__main__':
    check = '--check' in sys.argv
    for name, data in products().items():
        path = APP / name
        if check:
            if not path.exists() or path.read_bytes() != data:
                raise SystemExit(f'Mismatch: {path}')
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
    print(f'Verified {len(FRAMES) + len(SIGNETS) + len(ICONS)} source crops and {len(BODIES) + len(EXTRA_BODIES)} actor bodies and {len(WORK_POSES)} work stances × {len(PALETTES)} palettes, manifest and unmodified font.' if check else 'Exported small settlement asset set.')
