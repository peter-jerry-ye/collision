///|
#cfg(target="wasm-gc")
test "demo keeps 140 distinct entries in bounds and disjoint" {
  start()
  for _ in 0..<30 {
    update()
    assert_eq(array.length(), NUM)
    assert_eq(tree.val.search(rect).length(), NUM)
    for tank in array {
      assert_true(tank.rect.inside(rect))
      let matches = tree.val.search(tank.rect)
      assert_eq(matches.length(), 1)
      assert_true(matches.contains(tank))
    }
  }
}
