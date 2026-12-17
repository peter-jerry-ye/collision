///|
fn box(x : Int32, y : Int32, right : Int32, bottom : Int32) -> @lib.Rect {
  { top_left: { x, y, }, bottom_right: { x: right, y: bottom, }, }
}

///|
test "closed bounds include contact at a single pixel" {
  let rect = box(-2, -3, 4, 5)
  assert_true(rect.intersect(box(4, 5, 8, 9)))
  assert_false(rect.intersect(box(5, 5, 8, 9)))
  assert_true(box(4, 5, 4, 5).inside(rect))
  assert_false(box(4, 5, 5, 5).inside(rect))
}

///|
test "split odd negative bounds into disjoint children and retain spanning entries" {
  let bounds = box(-32, -32, 0, 0)
  let cross = box(-17, -17, -15, -15)
  let left = box(-16, -16, -16, -16)
  let right = box(-15, -15, -15, -15)
  let tree = @lib.QuadTree::new(bounds).insert(cross).insert(left).insert(right)
  guard tree is Tree(_, items, ul, ur, dl, dr) else { fail("expected split") }
  assert_true(items.to_array() == [cross])
  assert_true(ul.rect() == box(-32, -32, -16, -16))
  assert_true(ur.rect() == box(-15, -32, 0, -16))
  assert_true(dl.rect() == box(-32, -15, -16, 0))
  assert_true(dr.rect() == box(-15, -15, 0, 0))
  let reduced = tree.delete(left).delete(right)
  assert_true(reduced is Leaf(_, _))
  assert_true(reduced.search(bounds).to_array() == [cross])
  assert_eq(tree.search(cross).length(), 3)
  assert_eq(tree.insert(left).delete(left).search(left).length(), 1)
}

///|
test "thin regions never split into invalid children" {
  let bounds = box(0, 0, 127, 0)
  let tree = @lib.QuadTree::new(bounds)
    .insert(box(0, 0, 1, 0))
    .insert(box(88, 0, 99, 0))
  assert_true(tree is Leaf(_, _))
  assert_eq(tree.search(box(90, 0, 90, 0)).length(), 1)
}

///|
test "indexed results agree with a linear scan before and after deletes" {
  let entries = [ for i in 0..<96 => box(i, i * 7 % 93, i + 4, i * 7 % 93 + 2) ]
  let mut tree = @lib.QuadTree::new(box(0, 0, 99, 99))
  for entry in entries {
    tree = tree.insert(entry)
  }
  for count in [96, 64, 32, 0] {
    for x in -2..<104 {
      let query = box(x, x % 31, x + 11, x % 31 + 65)
      let expected = entries[:count].to_owned().filter(r => r.intersect(query))
      let actual = tree.search(query)
      assert_eq(actual.length(), expected.length())
      for r in expected {
        assert_true(actual.contains(r))
      }
    }
    if count > 0 {
      for entry in entries[count - 32:count] {
        tree = tree.delete(entry)
      }
    }
  }
}

///|
test "ahead excludes self, honors the far edge and reports free pixels" {
  let center = box(20, 20, 22, 22)
  let mut tree = @lib.QuadTree::new(box(0, 0, 40, 40)).insert(center)
  let directions : Array[@lib.Direction] = [Up, Down, Left, Right]
  for d in directions {
    tree = tree.insert(center.move(d, 7))
  }
  for d in directions {
    assert_true(tree.ahead(d, 4, center).to_array().is_empty())
    assert_true(tree.ahead(d, 5, center).to_array() == [(center.move(d, 7), 4)])
    assert_true(d.clockwise().counter_clockwise() == d)
  }
  let adjacent = center.move(Right, 3)
  assert_true(
    tree.insert(adjacent).ahead(Right, 1, center).to_array() == [(adjacent, 0)],
  )
}
