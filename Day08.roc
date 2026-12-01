import cli.File
import cli.Stdout
import parser.Parser
import Assert

Day08 := {}.{
    run! = || {
        lines = File.open_reader!("day08.txt")?
            .lines()
            .collect!()
        cxns = lines
            .map_try(|line| (junction_box).parse_str(line?))?
            |> all_connections()
            .sort()
        p = cxns
            .take_first(1000)
            |> circuits_from_connections()
            .map(Set.len)
            .sort()
            .take_last(3)
            .fold(1, U64.times)
        _ = Stdout.line!("Day 08, part 1: ${p.to_str()}")?
        last_p = cxns
            |> connect_all_last(lines.len())
            .boxes
            .map(|b| b.x)
            .fold(1, U64.times)
        Stdout.line!("Day 08, part 2: ${last_p.to_str()}")
    }
}

JunctionBox := { x: U64, y: U64, z: U64 }.{
    is_eq = |this, that|
        this.x == that.x
            and this.y == that.y
            and this.z == that.z

    to_hash = |this, hasher|
        this.z.to_hash(this.y.to_hash(this.x.to_hash(hasher)))
}

Connection := { boxes: Set(JunctionBox), length: F64 }.{
    make = |box1, box2|
        Connection.{
            boxes: Set.from_list([box1, box2]),
            length: distance_between(box1, box2)
        }

    order_relative_to = |this, that|
        if this.length < that.length
            Before
        else if this.length > that.length
            After
        else
            Same

    is_eq = |this, that|
        this.boxes == that.boxes
}

distance_between = |this, that|
    (
        this.x.abs_diff(that.x).pow(2)
        + this.y.abs_diff(that.y).pow(2)
        + this.z.abs_diff(that.z).pow(2)
    ).to_f64()
        .sqrt()

junction_box = Parser.const(|x| |y| |z| { x, y, z})
    .keep(Parser.Utf8.digits({}))
    .skip(Parser.Utf8.codeunit(','))
    .keep(Parser.Utf8.digits({}))
    .skip(Parser.Utf8.codeunit(','))
    .keep(Parser.Utf8.digits({}))

all_connections = |boxes| {
    do = |bs, connections|
        match bs {
            [] => connections
            [b0, .. as rest] =>
                do(
                    rest,
                    rest.map(|b| Connection.make(b0, b))
                        .concat(connections)
                )
        }

    do(boxes, [])
}

circuits_from_connections = |connections| {
    do = |cxns, circuits|
        match cxns {
            [] => circuits
            [cxn, .. as rest] => {
                (circ_new, circs_new) = circuits.fold(
                    (cxn.boxes, []),
                    |(circ0, cs), circ1|
                        if circ0.intersection(circ1).is_empty()
                            (circ0, cs.append(circ1))
                        else
                            (circ0.union(circ1), cs)
                )
                do(rest, circs_new.append(circ_new))
            }
        }

    do(connections, [])
}

connect_all_last = |connections, box_count| {
    do = |cxns, circuits|
        match cxns {
            [] => crash "unreachable"
            [cxn, .. as rest] => {
                (circ_new, circs_new) = circuits.fold(
                    (cxn.boxes, []),
                    |(circ0, cs), circ1|
                        if circ0.intersection(circ1).is_empty()
                            (circ0, cs.append(circ1))
                        else
                            (circ0.union(circ1), cs)
                )
                if circ_new.len() == box_count
                    cxn
                else
                    do(rest, circs_new.append(circ_new))
            }
        }

    do(connections, [])
}


# tests

expect Assert.equal(
    JunctionBox.{ x: 162, y: 817, z: 812 },
    (junction_box).parse_str("162,817,812")?
)

expect {
    a = JunctionBox.{ x: 1, y: 1, z:1 }
    b = JunctionBox.{ x: 2, y: 2, z:2 }
    c = JunctionBox.{ x: 4, y: 4, z:4 }
    Assert.equal(
        [
            Connection.make(a, b),
            Connection.make(b, c),
            Connection.make(a, c),

        ],
        all_connections([a, b, c]).sort()
    )
}

expect {
    a = JunctionBox.{ x: 1, y: 1, z:1 }
    b = JunctionBox.{ x: 2, y: 2, z:2 }
    c = JunctionBox.{ x: 4, y: 4, z:4 }
    d = JunctionBox.{ x: 7, y: 7, z:7 }
    e = JunctionBox.{ x: 8, y: 8, z:8 }

    Assert.equal(
        [
            Set.from_list([d, e]),
            Set.from_list([a, b, c]),
        ],
        circuits_from_connections([
            Connection.make(a, b),
            Connection.make(b, c),
            Connection.make(a, c),
            Connection.make(d, e),
        ]).sort_by(|circ| circ.len())
    )
}

expect {
    input = \\162,817,812
            \\57,618,57
            \\906,360,560
            \\592,479,940
            \\352,342,300
            \\466,668,158
            \\542,29,236
            \\431,825,988
            \\739,650,466
            \\52,470,668
            \\216,146,977
            \\819,987,18
            \\117,168,530
            \\805,96,715
            \\346,949,466
            \\970,615,88
            \\941,993,340
            \\862,61,35
            \\984,92,344
            \\425,690,689

    Assert.equal(
        40,
        input.split_on("\n")
            .map_try(|line| (junction_box).parse_str(line))?
            |> all_connections()
            .sort()
            .take_first(10)
            |> circuits_from_connections()
            .map(Set.len)
            .sort()
            .take_last(3)
            .fold(1, U64.times)
    )
}

expect {
    input = [
        "162,817,812",
        "57,618,57",
        "906,360,560",
        "592,479,940",
        "352,342,300",
        "466,668,158",
        "542,29,236",
        "431,825,988",
        "739,650,466",
        "52,470,668",
        "216,146,977",
        "819,987,18",
        "117,168,530",
        "805,96,715",
        "346,949,466",
        "970,615,88",
        "941,993,340",
        "862,61,35",
        "984,92,344",
        "425,690,689",
    ]

    last_cxn = input
        .map_try(|line| (junction_box).parse_str(line))?
        |> all_connections()
        .sort()
        |> connect_all_last(input.len())

    Assert.equal(
        25272,
        last_cxn.boxes
            .map(|b| b.x)
            .fold(1, U64.times)
    )
}
