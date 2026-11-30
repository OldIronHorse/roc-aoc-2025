import cli.File
import cli.Stdout
import parser.Parser
import Assert

Day05 := {}.{
    run! = || {
        s = File.open_reader!("day05.txt")?
            .lines()
            .collect!()
            .fold_try(
                "",
                |text, line| "${text}${line?}\n" |> Ok
            )?
            .drop_suffix("\n")
        ingredients = Ingredients.from_spec((IngredientsSpec.parser).parse_str(s)?)?
        _ = Stdout.line!("Day 05, part 1: ${ingredients.fresh_ids().len().to_str()}")?
        _ = Stdout.line!("Day 05, part 2: ${IdRange.merge_all(ingredients.fresh_ranges).map(IdRange.size).sum().to_str()}")?
        Ok({})
    }
}

Id := [Id(U128)].{
    from_spec = |spec| U128.from_str(spec.id)? |> Id |> Ok

    is_lt = |Id(this), Id(that)|
        this < that

    is_gt = |Id(this), Id(that)|
        this > that

    is_lte = |Id(this), Id(that)|
        this <= that

    is_gte = |Id(this), Id(that)|
        this >= that

    value = |Id(this)| this

    is_eq = |Id(this), Id(that)|
        this == that

    max = |Id(this), Id(that)|
        Id(this.max(that))
}

IdRange := { min: Id, max: Id }.{
    from_spec = |spec|
        IdRange.{
            min: Id.from_spec(spec.min)?,
            max: Id.from_spec(spec.max)?,
        } |> Ok

    contains = |this, n|
        n >= this.min and n <= this.max

    is_eq = |this, that|
        this.min == that.min and this.max == that.max

    order_relative_to = |this, that|
        match (this.min, that.min) {
            (ts, tt) if ts < tt => Before
            (ts, tt) if ts > tt => After
            _ => Same
        }

    size = |{ min: Id(min), max: Id(max) }|
        max - min + 1

    merge_all : List(IdRange) -> List(IdRange)
    merge_all = |ranges| {
        do = |merged, to_merge|
            match (merged, to_merge) {
                (_, []) => merged
                ([.. as mds, md], [tm, .. as tms]) =>
                    match md.merge(tm) {
                        Ok(md1) => do(mds.append(md1), tms)
                        Err(_) => do(merged.append(tm), tms)
                    }
                ([], _) => crash "unreachable"
            }

        match ranges.sort() {
            [m, .. as tm] => do([m], tm)
            rs => rs
        }
    }

    # assumes this.min <= that min
    merge = |this, that|
        if this.max >= that.min
            Ok({ ..this, max: this.max.max(that.max) })
        else
            Err(NoOverlap)
}

IdSpec := { id: Str }.{
    parser = Parser.const(|id| IdSpec.{ id })
        .keep(Parser.Utf8.codeunit_satisfies(|b| b >= '0' and b <= '9')
            .one_or_more()
            .map(Str.from_utf8_lossy))

    is_eq = |this, that|
        this.id == that.id
}

IdRangeSpec := { min: IdSpec, max: IdSpec }.{
    parser : Parser(Parser.Utf8.Bytes, IdRangeSpec, _)
    parser = Parser.const(|min| |max| { min, max })
            .keep(IdSpec.parser)
            .skip(Parser.Utf8.codeunit('-'))
            .keep(IdSpec.parser)

    is_eq = |this, that|
        this.min == that.min
            and this.max == that.max
}

Ingredients := { fresh_ranges: List(IdRange), ids: List(Id) }.{
    from_spec = |spec|
        Ingredients.{
            fresh_ranges: spec.fresh_ranges.map_try(|r| IdRange.from_spec(r))?,
            ids: spec.ids.map_try(|i| Id.from_spec(i))?,
        } |> Ok

    is_eq = |this, that|
        this.fresh_ranges == that.fresh_ranges
            and this.ids == that.ids

    fresh_ids = |this|
        this.ids.keep_if(|id_| this.fresh_ranges.any(|r| r.contains(id_)))

    all_fresh_ids = |this|
        this.fresh_ranges.fold(
            Set.empty(),
            |acc, r| acc.union(Set.from_iter(r.min.value().to(r.max.value())))
        )
}
IngredientsSpec := { fresh_ranges: List(IdRangeSpec), ids: List(IdSpec) }.{
    parser : Parser(Parser.Utf8.Bytes, IngredientsSpec, _)
    parser = Parser.const(|fresh_ranges| |ids_| { fresh_ranges, ids: ids_})
        .keep(IngredientsSpec.ranges)
        .skip(Parser.Utf8.string("\n\n"))
        .keep(IngredientsSpec.ids)

    ranges = IdRangeSpec.parser.sep_by(Parser.Utf8.codeunit('\n'))

    ids = IdSpec.parser.sep_by(Parser.Utf8.codeunit('\n'))

    is_eq = |this, that|
        this.fresh_ranges == that.fresh_ranges
            and this.ids == that.ids
}

# tests

expect Assert.equal(
    IdRangeSpec.{ min: IdSpec.{ id: "3" }, max: IdSpec.{ id: "5" } },
    (IdRangeSpec.parser).parse_str("3-5")?
)
expect Assert.equal({ id: "123" }, (IdSpec.parser).parse_str("123")?)
expect Assert.equal(
    3,
    IngredientsSpec.{
        fresh_ranges: [
            IdRangeSpec.{ min: IdSpec.{ id: "3" }, max: IdSpec.{ id: "5" } },
            { min: { id: "10" }, max: { id: "14" } },
            { min: { id: "16" }, max: { id: "20" } },
            { min: { id: "12" }, max: { id: "18" } },
        ],
        ids: ["1", "5", "8", "11", "17", "32"].map(|id| IdSpec.{ id }),
    } |> Ingredients.from_spec()?.fresh_ids().len()
)
expect Assert.equal(
    14,
    IngredientsSpec.{
        fresh_ranges: [
            IdRangeSpec.{ min: IdSpec.{ id: "3" }, max: IdSpec.{ id: "5" } },
            { min: { id: "10" }, max: { id: "14" } },
            { min: { id: "16" }, max: { id: "20" } },
            { min: { id: "12" }, max: { id: "18" } },
        ],
        ids: [],
    } |> Ingredients.from_spec()?.all_fresh_ids().len()
)
expect Assert.equal(
    IngredientsSpec.{
        fresh_ranges: [
            IdRangeSpec.{ min: IdSpec.{ id: "3" }, max: IdSpec.{ id: "5" } },
            { min: { id: "10" }, max: { id: "14" } },
            { min: { id: "16" }, max: { id: "20" } },
            { min: { id: "12" }, max: { id: "18" } },
        ],
        ids: ["1", "5", "8", "11", "17", "32"].map(|id| IdSpec.{ id }),
    },
    (IngredientsSpec.parser).parse_str(\\3-5
                                   \\10-14
                                   \\16-20
                                   \\12-18
                                   \\
                                   \\1
                                   \\5
                                   \\8
                                   \\11
                                   \\17
                                   \\32
    )?
)

expect Assert.equal(
    { min: Id(10), max: Id(18) },
    IdRange.{ min: Id(10), max: Id(14) }.merge({ min: Id(12), max: Id(18)})?
)

expect Assert.equal(
    [
        { min: Id(3), max: Id(5) },
        { min: Id(10), max: Id(14) },
        { min: Id(12), max: Id(18) },
        { min: Id(16), max: Id(20) },
    ],
    [
        IdRange.{ min: Id(10), max: Id(14) },
        { min: Id(3), max: Id(5) },
        { min: Id(16), max: Id(20) },
        { min: Id(12), max: Id(18) },
    ].sort()
)

expect Assert.equal(
    [
        { min: Id(3), max: Id(5) },
        { min: Id(10), max: Id(20) },
    ],
    IdRange.merge_all([
        IdRange.{ min: Id(10), max: Id(14) },
        { min: Id(3), max: Id(5) },
        { min: Id(16), max: Id(20) },
        { min: Id(12), max: Id(18) },
    ])
)

expect Assert.equal(
    14,
    IdRange.merge_all([
        IdRange.{ min: Id(10), max: Id(14) },
        { min: Id(3), max: Id(5) },
        { min: Id(16), max: Id(20) },
        { min: Id(12), max: Id(18) },
    ]).map(IdRange.size).sum()
)
