/** Development aids: the owner takes them out for the final release by switching them off here. */

export const DEV: { SKIP_SCENE: boolean } = {
  /**
   * SKIP SCENE in the pause menus: every story scene's, and the Green Zone walk's while it is
   * played as the story's 1.0. A development aid (the owner: "skip scene will be removed later
   * for final release"); false takes it out of both menus.
   */
  SKIP_SCENE: true,
};
