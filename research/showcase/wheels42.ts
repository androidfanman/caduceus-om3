// The Color Mix and Color Filter wheels as LookLab draws them: raw RGBA for wheel42.py (mix.rgba 320x320, filt.rgba 312x312).
//   cd webapp && npx vite-node ../research/showcase/wheels42.ts -- RAW
import fs from 'node:fs';
import { mixWheelPixels } from '../../webapp/src/mixwheel';
import { filterWheelPixels } from '../../webapp/src/filterwheel';
const dir = process.argv[process.argv.length - 1];
fs.writeFileSync(`${dir}/mix.rgba`, mixWheelPixels());
fs.writeFileSync(`${dir}/filt.rgba`, filterWheelPixels(true));
