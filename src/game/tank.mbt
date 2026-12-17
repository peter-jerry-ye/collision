///|
#derive(Debug)
pub(all) struct Tank {
  id : UInt32
  team : Int32
  direction : @lib.Direction
  rect : @lib.Rect
}

///|
pub impl Eq for Tank with fn equal(self, other) {
  self.id == other.id
}

///|
pub const SIZE = 8

///|
pub fn Tank::new(
  id : UInt32,
  pos : @lib.Point,
  team~ : Int32 = 0,
  direction~ : @lib.Direction = Up,
) -> Tank {
  {
    id,
    team,
    direction,
    rect: {
      top_left: pos,
      bottom_right: { x: pos.x + SIZE, y: pos.y + SIZE, },
    },
  }
}

///|
pub impl @lib.Boxed for Tank with fn rect(self) {
  self.rect
}

///|
pub impl @lib.Draw for Tank with fn draw(self) {
  @wasm4.set_draw_colors(1)
  @wasm4.set_draw_colors(3, index=2)
  @lib.Draw::draw(self.rect)
  @wasm4.set_draw_colors(2)
  @wasm4.set_draw_colors(0, index=2)
  @wasm4.text(
    self.team.to_string(),
    self.rect.top_left.x + 1,
    self.rect.top_left.y + 1,
  )
  match self.direction {
    Left =>
      @wasm4.line(
        self.rect.top_left.x,
        self.rect.top_left.y,
        self.rect.top_left.x,
        self.rect.bottom_right.y,
      )
    Right =>
      @wasm4.line(
        self.rect.bottom_right.x,
        self.rect.top_left.y,
        self.rect.bottom_right.x,
        self.rect.bottom_right.y,
      )
    Up =>
      @wasm4.line(
        self.rect.top_left.x,
        self.rect.top_left.y,
        self.rect.bottom_right.x,
        self.rect.top_left.y,
      )
    Down =>
      @wasm4.line(
        self.rect.top_left.x,
        self.rect.bottom_right.y,
        self.rect.bottom_right.x,
        self.rect.bottom_right.y,
      )
  }
}
