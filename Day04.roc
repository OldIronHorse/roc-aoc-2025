import cli.File
import cli.Stdout
import parser.Parser
import Assert

Day04 := {}.{
    run! = || {
        rolls = File.open_reader!("day04.txt")?
            .lines()
            .collect!()
            .map_try(|l| l)?
            .map_with_index(row_from_str)
            .fold(Set.empty(), Set.union)
        accessible_rolls = rolls.keep_if(|r| neighbour_count(r, rolls) < 4)
        _ = Stdout.line!("Day 04, part 1, accessible rolls: ${accessible_rolls.len().to_str()}")
        removed_rolls = remove_all_accessible(rolls)
        _ = Stdout.line!("Day 04, part 2, removable rolls: ${removed_rolls.len().to_str()}")
        Ok({})
    }
}

Pos : { x: U64, y: U64 }

row_from_str = |s, r|
    s.to_utf8()
        .fold_with_index(Set.empty(), |row, c, i| if c == '@' row.insert({ x: i, y: r }) else row)

neighbour_count : Pos, Set(Pos) -> U64
neighbour_count = |{x, y}, rolls|
    Set.empty()
        .union(Set.from_list(if x > 0 and y > 0 [{ x: x - 1, y: y - 1}] else []))
        .union(Set.from_list(if y > 0 [{ x, y: y - 1}, { x: x + 1, y: y - 1}] else []))
        .union(Set.from_list(if x > 0 [{ x: x - 1, y}, { x: x - 1, y: y + 1}] else []))
        .union(Set.from_list([{ x: x + 1, y }, { x, y: y + 1 }, { x: x + 1, y: y + 1 }]))
        .intersection(rolls)
        .len()

remove_all_accessible = |rolls| {
    do = |rs, removed| {
        acc = rs.keep_if(|r| neighbour_count(r, rs) < 4)
        if acc.is_empty()
            removed
        else
           do(rs.difference(acc), removed.union(acc))
    }

    do(rolls, Set.empty())
}

# tests

expect Assert.equal(
    [
        { x: 2, y: 0 },
        { x: 3, y: 0 },
        { x: 5, y: 0 },
        { x: 6, y: 0 },
        { x: 7, y: 0 },
        { x: 8, y: 0 },
    ] |> Set.from_list(),
    row_from_str("..@@.@@@@.", 0)
)

test_rolls = \\..@@.@@@@.
             \\@@@.@.@.@@
             \\@@@@@.@.@@
             \\@.@@@@..@.
             \\@@.@@@@.@@
             \\.@@@@@@@.@
             \\.@.@.@.@@@
             \\@.@@@.@@@@
             \\.@@@@@@@@.
             \\@.@.@@@.@.
    .split_on("\n")
    .map_with_index(row_from_str)
    .fold(Set.empty(), Set.union)

expect {
    Assert.equal(4, neighbour_count({ x: 4, y: 1}, test_rolls))
        and Assert.equal(2, neighbour_count({ x: 0, y: 0}, test_rolls))
}

expect Assert.equal(43, remove_all_accessible(test_rolls).len())
