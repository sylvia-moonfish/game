# The state holds ids; text on screen comes from locale files by key

Names, origins, species and reasons are stored in the state as ids into `data/*.csv`, and every word shown on screen is looked up by key in `locale/*.csv`; scenes and scripts contain no text in any language. A row can then be renamed or translated without breaking saves, and tests can refuse any text written into code.
