///|
pub(open) trait Boxed {
  fn rect(Self) -> Rect
}

///|
pub impl Boxed for Rect with fn rect(self) {
  self
}

///|
#derive(Debug)
pub(all) enum QuadTree[T] {
  Leaf(Rect, @list.List[T])
  Tree(Rect, @list.List[T], QuadTree[T], QuadTree[T], QuadTree[T], QuadTree[T])
}

///|
pub fn[T] QuadTree::new(rect : Rect) -> QuadTree[T] {
  Leaf(rect, @list.List([]))
}

///|
pub impl[T : Draw] Draw for QuadTree[T] with fn draw(self) {
  @wasm4.set_draw_colors(0)
  @wasm4.set_draw_colors(2, index=2)
  Draw::draw(self.rect())
  match self {
    Leaf(_, objects) => objects.each(Draw::draw)
    Tree(_, objects, ul, ur, dl, dr) => {
      objects.each(Draw::draw)
      Draw::draw(ul)
      Draw::draw(ur)
      Draw::draw(dl)
      Draw::draw(dr)
    }
  }
}

///|
pub fn[T] QuadTree::rect(self : QuadTree[T]) -> Rect {
  match self {
    Leaf(rect, _) | Tree(rect, _, _, _, _, _) => rect
  }
}

///|
const MIN_SIZE = 10

///|
/// Inclusive integer bounds: split between pixels, not through a shared row or column.
fn[T] split(rect : Rect) -> QuadTree[T] {
  let { top_left: lo, bottom_right: hi, } = rect
  let x = lo.x + (hi.x - lo.x) / 2
  let y = lo.y + (hi.y - lo.y) / 2
  Tree(
    rect,
    @list.List([]),
    Leaf({ top_left: lo, bottom_right: { x, y, }, }, @list.List([])),
    Leaf(
      { top_left: { x: x + 1, y: lo.y, }, bottom_right: { x: hi.x, y, }, },
      @list.List([]),
    ),
    Leaf(
      { top_left: { x: lo.x, y: y + 1, }, bottom_right: { x, y: hi.y, }, },
      @list.List([]),
    ),
    Leaf(
      { top_left: { x: x + 1, y: y + 1, }, bottom_right: hi, },
      @list.List([]),
    ),
  )
}

///|
/// Insert once, keeping rectangles that span a split in the parent.
pub fn[T : Boxed] QuadTree::insert(
  self : QuadTree[T],
  object : T,
) -> QuadTree[T] {
  let obj = object.rect()
  fn add(node : QuadTree[T]) -> QuadTree[T] {
    match node {
      Leaf(r, objects) =>
        if objects.is_empty() ||
          r.bottom_right.x - r.top_left.x <= MIN_SIZE ||
          r.bottom_right.y - r.top_left.y <= MIN_SIZE {
          Leaf(r, objects.prepend(object))
        } else {
          objects.fold(init=add(split(r)), QuadTree::insert)
        }
      Tree(r, items, ul, ur, dl, dr) =>
        if obj.inside(ul.rect()) {
          Tree(r, items, add(ul), ur, dl, dr)
        } else if obj.inside(ur.rect()) {
          Tree(r, items, ul, add(ur), dl, dr)
        } else if obj.inside(dl.rect()) {
          Tree(r, items, ul, ur, add(dl), dr)
        } else if obj.inside(dr.rect()) {
          Tree(r, items, ul, ur, dl, add(dr))
        } else {
          Tree(r, items.prepend(object), ul, ur, dl, dr)
        }
    }
  }
  add(self)
}

///|
/// Delete using the object's indexed bounds, before moving the object.
pub fn[T : Boxed + Eq] QuadTree::delete(
  self : QuadTree[T],
  object : T,
) -> QuadTree[T] {
  let obj = Boxed::rect(object)
  fn remove(node : QuadTree[T]) -> QuadTree[T] {
    match node {
      Leaf(r, items) => Leaf(r, items.filter(t => t != object))
      Tree(r, items, ul, ur, dl, dr) => {
        let items = items.filter(t => t != object)
        let ul = if obj.inside(ul.rect()) { remove(ul) } else { ul }
        let ur = if obj.inside(ur.rect()) { remove(ur) } else { ur }
        let dl = if obj.inside(dl.rect()) { remove(dl) } else { dl }
        let dr = if obj.inside(dr.rect()) { remove(dr) } else { dr }
        match (ul, ur, dl, dr) {
          (Leaf(_, Empty), Leaf(_, Empty), Leaf(_, Empty), Leaf(_, Empty)) =>
            Leaf(r, items)
          _ => Tree(r, items, ul, ur, dl, dr)
        }
      }
    }
  }
  remove(self)
}

///|
/// Return each indexed entry intersecting the closed query rectangle.
pub fn[T : Boxed] QuadTree::search(
  self : QuadTree[T],
  rect : Rect,
) -> @list.List[T] {
  let mut result : @list.List[T] = @list.List([])
  fn collect(items : @list.List[T]) -> Unit {
    result = items.filter(o => o.rect().intersect(rect)).concat(result)
  }
  fn visit(node : QuadTree[T]) -> Unit {
    match node {
      Leaf(_, items) => collect(items)
      Tree(_, items, ul, ur, dl, dr) => {
        collect(items)
        if rect.intersect(ul.rect()) {
          visit(ul)
        }
        if rect.intersect(ur.rect()) {
          visit(ur)
        }
        if rect.intersect(dl.rect()) {
          visit(dl)
        }
        if rect.intersect(dr.rect()) {
          visit(dr)
        }
      }
    }
  }
  visit(self)
  result
}

///|
/// For initially disjoint objects, return blockers and the free pixels before contact.
pub fn[T : Boxed + Eq] QuadTree::ahead(
  self : QuadTree[T],
  direction : Direction,
  distance : Int32,
  object : T,
) -> Iter[(T, Int32)] {
  let { top_left: { x: x0, y: y0, }, bottom_right: { x: x1, y: y1, }, } = Boxed::rect(
    object,
  )
  let strip : Rect = match direction {
    Up =>
      {
        top_left: { x: x0, y: y0 - distance, },
        bottom_right: { x: x1, y: y0, },
      }
    Down =>
      {
        top_left: { x: x0, y: y1, },
        bottom_right: { x: x1, y: y1 + distance, },
      }
    Left =>
      {
        top_left: { x: x0 - distance, y: y0, },
        bottom_right: { x: x0, y: y1, },
      }
    Right =>
      {
        top_left: { x: x1, y: y0, },
        bottom_right: { x: x1 + distance, y: y1, },
      }
  }
  self
  .search(strip)
  .iter()
  .filter(o => o != object)
  .map(o => {
    let r = Boxed::rect(o)
    let gap = match direction {
      Up => y0 - r.bottom_right.y - 1
      Down => r.top_left.y - y1 - 1
      Left => x0 - r.bottom_right.x - 1
      Right => r.top_left.x - x1 - 1
    }
    (o, gap)
  })
}
