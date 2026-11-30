/**
 * ALL tuning numbers live here: speeds, timers, thresholds, scores.
 * Units: distances in grid tiles (world units), time in seconds, speeds in tiles/second,
 * screen sizes in logical pixels.
 * One file per domain (display, colors, input, ui, fx, audio, motion, greenZone, story, combat);
 * import from here ('../config'), never from a domain file.
 */
export * from './display';
export * from './colors';
export * from './input';
export * from './ui';
export * from './fx';
export * from './audio';
export * from './motion';
export * from './greenZone';
export * from './story';
export * from './combat';
