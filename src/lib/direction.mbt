///|
#derive(Eq, Debug)
pub(all) enum Direction {
  Left
  Right
  Up
  Down
}

///|
pub fn Direction::clockwise(self : Direction) -> Direction {
  match self {
    Left => Up
    Up => Right
    Right => Down
    Down => Left
  }
}

///|
pub fn Direction::counter_clockwise(self : Direction) -> Direction {
  match self {
    Left => Down
    Down => Right
    Right => Up
    Up => Left
  }
}

///|
pub(open) trait Draw {
  fn draw(Self) -> Unit
}

///|
#derive(Eq, Debug)
pub(all) struct Point {
  x : Int32
  y : Int32
}

///|
pub fn Point::move(
  self : Point,
  direction : Direction,
  distance : Int32,
) -> Point {
  match direction {
    Up => { ..self, y: self.y - distance, }
    Down => { ..self, y: self.y + distance, }
    Left => { ..self, x: self.x - distance, }
    Right => { ..self, x: self.x + distance, }
  }
}

///|
#derive(Eq, Debug)
pub(all) struct Rect {
  top_left : Point
  bottom_right : Point
}

///|
pub fn Rect::move(self : Rect, direction : Direction, distance : Int32) -> Rect {
  {
    top_left: self.top_left.move(direction, distance),
    bottom_right: self.bottom_right.move(direction, distance),
  }
}

///|
pub impl Draw for Rect with fn draw(self) {
  @wasm4.rect(
    self.top_left.x,
    self.top_left.y,
    self.bottom_right.x - self.top_left.x + 1,
    self.bottom_right.y - self.top_left.y + 1,
  )
}

///|
pub fn Rect::intersect(self : Rect, other : Rect) -> Bool {
  if self.bottom_right.x < other.top_left.x ||
    self.top_left.x > other.bottom_right.x {
    return false
  }
  if self.bottom_right.y < other.top_left.y ||
    self.top_left.y > other.bottom_right.y {
    return false
  }
  true
}

///|
pub fn Rect::inside(self : Rect, other : Rect) -> Bool {
  self.bottom_right.x <= other.bottom_right.x &&
  self.top_left.x >= other.top_left.x &&
  self.bottom_right.y <= other.bottom_right.y &&
  self.top_left.y >= other.top_left.y
}
