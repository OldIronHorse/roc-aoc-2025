import cli.File
import cli.Stdout
import cli.Stderr
import parser.Parser
import Assert

Day07 := {}.{
    run! = || {
        match File.open_reader!("day07.txt")?.lines().next!() {
            One({ item, rest }) => {
                beams = rest.fold!(
                    Beams.start(item?)?,
                    |bs, line| bs.apply(line.ok_or(""))
                )
                Stdout.line!("Day 07, part 1: ${beams.splits.to_str()}")
            }
            Done | Skip(_) => Err(InvalidFile)
        }
    }
}

Beams := { beams: Set(U64), splits: U64 }.{
    start : Str -> Try(Beams, _)
    start = |line| {
        beams = line.to_utf8()
            .find_first_index(|c| c == 'S')?
            |> Set.single
        Ok({ beams, splits: 0 })
    }

    apply : Beams, Str -> Beams
    apply = |beams, line| {
        splitters = line.to_utf8().fold_with_index(
            Set.empty(),
            |ss, c, i| if c == '^' ss.insert(i) else ss
        )
        splits = beams.beams.intersection(splitters)
        {
            beams: splits.fold(
                beams.beams.difference(splits),
                |ns, i| ns.insert(i - 1).insert(i + 1)
            ),
            splits: beams.splits + splits.len(),
        }
    }

    is_eq = |this, that|
        this.beams == that.beams
            and this.splits == that.splits
}

# tests

expect Assert.equal(
    {
        beams: Set.single(7),
        splits: 0,
    },
    Beams.start(".......S.....")?
)
expect Assert.equal(
    {
        beams: Set.single(7),
        splits: 4,
    },
    Beams.{
        beams: Set.single(7),
        splits: 4,
    }.apply(".............")
)
expect Assert.equal(
    {
        beams: Set.from_list([6, 8]),
        splits: 5,
    },
    Beams.{
        beams: Set.single(7),
        splits: 4,
    }.apply(".......^.....")
)
expect Assert.equal(
    21,
    [
        "...............",
        ".......^.......",
        "...............",
        "......^.^......",
        "...............",
        ".....^.^.^.....",
        "...............",
        "....^.^...^....",
        "...............",
        "...^.^...^.^...",
        "...............",
        "..^...^.....^..",
        "...............",
        ".^.^.^.^.^...^.",
        "...............",
    ].fold(Beams.start(".......S.......")?, Beams.apply).splits
)
