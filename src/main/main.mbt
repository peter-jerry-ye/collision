///|
let rect : @lib.Rect = {
  top_left: { x: 0, y: 0, },
  bottom_right: { x: 159, y: 159, },
}

///|
let tree : Ref[@lib.QuadTree[@game.Tank]] = Ref(@lib.QuadTree::new(rect))

///|
let array : Array[@game.Tank] = []

///|
const NUM = 140

///|
#export_name("start")
pub fn start() -> Unit {
  let random = @random.Rand::pcg(1, 2)
  tree.val = @lib.QuadTree::new(rect)
  array.clear()
  for i in 0..<NUM {
    for ;; {
      let tank = @game.Tank::new(i.reinterpret_as_uint() + 1, {
        x: random.int(limit=160 - @game.SIZE),
        y: random.int(limit=160 - @game.SIZE),
      })
      if tree.val.search(tank.rect).is_empty() {
        tree.val = tree.val.insert(tank)
        array.push(tank)
        break
      }
    }
  }
}

///|
const SPEED = 5

///|
fn step() -> Unit {
  for i, tank in array {
    let wall = match tank.direction {
      Up => tank.rect.top_left.y
      Down => rect.bottom_right.y - tank.rect.bottom_right.y
      Left => tank.rect.top_left.x
      Right => rect.bottom_right.x - tank.rect.bottom_right.x
    }
    let distance = tree.val
      .ahead(tank.direction, SPEED, tank)
      .fold(init=SPEED.min(wall), (d, pair) => d.min(pair.1))
    let next = {
      ..tank,
      direction: if distance < SPEED {
        tank.direction.clockwise()
      } else {
        tank.direction
      },
      rect: tank.rect.move(tank.direction, distance),
    }
    array[i] = next
    tree.val = tree.val.delete(tank).insert(next)
  }
}

///|
#cfg(target="wasm")
#export_name("update")
pub fn update() -> Unit {
  step()
  array.each(@lib.Draw::draw)
}

///|
#cfg(target="wasm-gc")
pub fn update() -> Unit {
  step()
}
