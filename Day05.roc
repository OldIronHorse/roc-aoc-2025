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
        db = (Ingredients.parser).parse_str(s)?
        _ = Stdout.line!("Day 05, part 1: ${db.fresh_ids().len().to_str()}")?
        Ok({})
    }
}

Id := { id: Str }.{
    parser = Parser.const(|id| Id.{ id })
        .keep(Parser.Utf8.codeunit_satisfies(|b| b >= '0' and b <= '9')
            .one_or_more()
            .map(Str.from_utf8_lossy))

    is_gte : Id, Id -> Bool
    is_gte = |this, that|
        Str.count_utf8_bytes(this.id) > Str.count_utf8_bytes(that.id)
            or this.id == that.id
            or (Str.count_utf8_bytes(this.id) == Str.count_utf8_bytes(that.id)
                and this.id.to_utf8().map2(that.id.to_utf8(), |a, b| (a, b))
                    .fold_until(True, |_, (a, b)|
                        if a > b
                            Break(True)
                        else if a < b
                            Break(False)
                        else
                            Continue(True)
                    )
                )

    is_lte : Id, Id -> Bool
    is_lte = |this, that|
        Str.count_utf8_bytes(this.id) < Str.count_utf8_bytes(that.id)
            or this.id == that.id
            or (Str.count_utf8_bytes(this.id) == Str.count_utf8_bytes(that.id)
                and this.id.to_utf8().map2(that.id.to_utf8(), |a, b| (a, b))
                    .fold_until(True, |_, (a, b)|
                        if a < b
                            Break(True)
                        else if a > b
                            Break(False)
                        else
                            Continue(True)
                    )
                )

    is_eq : Id, Id -> Bool
    is_eq = |this, that|
        this.id == that.id
}

IdRange := { min: Id, max: Id }.{
    contains = |this, n|
        n >= this.min and n <= this.max

    is_eq = |this, that|
        this.min == that.min and this.max == that.max

    parser : Parser(Parser.Utf8.Bytes, IdRange, _)
    parser = Parser.const(|min| |max| { min, max })
            .keep(Id.parser)
            .skip(Parser.Utf8.codeunit('-'))
            .keep(Id.parser)

}

Ingredients := { fresh_ranges: List(IdRange), ids: List(Id) }.{
    parser : Parser(Parser.Utf8.Bytes, Ingredients, _)
    parser = Parser.const(|fresh_ranges| |ids_| { fresh_ranges, ids: ids_})
        .keep(Ingredients.ranges)
        .skip(Parser.Utf8.string("\n\n"))
        .keep(Ingredients.ids)

    ranges = IdRange.parser.sep_by(Parser.Utf8.codeunit('\n'))

    ids = Id.parser.sep_by(Parser.Utf8.codeunit('\n'))

    is_eq = |this, that|
        this.fresh_ranges == that.fresh_ranges
            and this.ids == that.ids

    fresh_ids = |this|
        this.ids.keep_if(|id_| this.fresh_ranges.any(|r| r.contains(id_)))
}

# tests

expect Assert.equal(
    IdRange.{ min: Id.{ id: "3" }, max: Id.{ id: "5" } },
    (IdRange.parser).parse_str("3-5")?
)
expect Assert.equal({ id: "123" }, (Id.parser).parse_str("123")?)
expect Assert.equal(
    3,
    Ingredients.{
        fresh_ranges: [
            IdRange.{ min: Id.{ id: "3" }, max: Id.{ id: "5" } },
            { min: { id: "10" }, max: { id: "14" } },
            { min: { id: "16" }, max: { id: "20" } },
            { min: { id: "12" }, max: { id: "18" } },
        ],
        ids: ["1", "5", "8", "11", "17", "32"].map(|id| Id.{ id }),
    }.fresh_ids().len()
)
expect Assert.equal(
    Ingredients.{
        fresh_ranges: [
            IdRange.{ min: Id.{ id: "3" }, max: Id.{ id: "5" } },
            { min: { id: "10" }, max: { id: "14" } },
            { min: { id: "16" }, max: { id: "20" } },
            { min: { id: "12" }, max: { id: "18" } },
        ],
        ids: ["1", "5", "8", "11", "17", "32"].map(|id| Id.{ id }),
    },
    (Ingredients.parser).parse_str(\\3-5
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
