import cli.File
import cli.Stdout
import cli.Stderr
import parser.Parser
import Assert

Day06 := {}.{
    run! = || {
        rows = File.open_reader!("day06.txt")?
            .lines()
            .collect!()
        match rows {
            [.. as number_rows, operator_row] => {
                ops = (operators).parse_str(operator_row?)?
                nrs = number_rows.map_try(|row| row)?
                total = evaluate(
                    nrs.map_try(|nr| (numbers).parse_str(nr))?,
                    ops
                ).sum()
                _ = Stdout.line!("Day 06, part 1: ${total.to_str()}")?
                c_total = ops.map2(cepha_parse(nrs)?, Operator.apply).sum()
                Stdout.line!("Day 06, part 2: ${c_total.to_str()}")

            }
            _ => Stderr.line!("bad format")
        }
    }
}

numbers = Parser.many(number)

number = Parser.const(|n| n)
    .skip(Parser.many(Parser.Utf8.codeunit(' ')))
    .keep(Parser.Utf8.digits({}))
    .skip(Parser.many(Parser.Utf8.codeunit(' ')))

Operator := [Mul, Add].{
    apply = |op, ns|
        match op {
            Add => ns.sum()
            Mul => ns.fold(1, |p, n| p * n)
        }

    is_eq = |this, that|
        match (this, that) {
            (Mul, Mul) | (Add, Add) => True
            _ => False
        }
}

operator = Parser.one_of([
    Parser.const(Mul).skip(Parser.Utf8.codeunit('*')),
    Parser.const(Add).skip(Parser.Utf8.codeunit('+')),
]).skip(Parser.many(Parser.Utf8.codeunit(' ')))

operators = Parser.many(operator)

evaluate : List(List(U64)), List(Operator) -> List(U64)
evaluate = |rows, ops|
    ops.map_with_index(|op, i|
        op.apply(rows.fold([], |ns, row| ns.append(row.get(i).ok_or(0))))
    )

cepha_parse = |rows| {
    do = |rs, nss|
        match rs {
            [[], ..] => Ok(nss)
            _ =>
                match nss {
                    [.. as rest_nss, ns] => {
                        cs = rs.map_try(List.first)?
                        if cs.all(|c| c == ' ')
                            do(
                                rs.map(|row| row.drop_first(1)),
                                nss.append([])
                            )
                        else
                            do(
                                rs.map(|row| row.drop_first(1)),
                                rest_nss.append(
                                    ns.append(cs
                                        .drop_if(|c| c == ' ')
                                        |> Str.from_utf8()?
                                        |> U64.from_str()?
                                    )
                                )
                            )
                    }
                    [] => crash "unrechable"
                }
        }

    do(rows.map(Str.to_utf8), [[]])
}

# tests

expect Assert.equal([123, 328, 51, 64], (numbers).parse_str("123 328  51 64")?)
expect Assert.equal([123, 328, 51, 64], (numbers).parse_str("123 328  51 64 ")?)

expect Assert.equal([Mul, Add, Mul, Add], (operators).parse_str("*   +   *   +  ")?)
expect Assert.equal([Mul, Add, Mul, Add], (operators).parse_str("*   +   *   +")?)

expect Assert.equal(
    [33210, 490, 4243455, 401],
    evaluate(
        [
            [123, 328, 51, 64],
            [45, 64, 387, 23],
            [6, 98, 215, 314],
        ],
        [Mul, Add, Mul, Add]
    )
)

expect Assert.equal(
    [[1, 24, 356], [369, 248, 8], [32, 581, 175], [623, 431, 4]],
    cepha_parse([
        "123 328  51 64 ",
        " 45 64  387 23 ",
        "  6 98  215 314",
    ])?
)
