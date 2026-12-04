// AsynchronousBlockTests.swift
// Machines
//
// Created by Morgan McColl.
// Copyright © 2023 Morgan McColl. All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions
// are met:
//
// 1. Redistributions of source code must retain the above copyright
//    notice, this list of conditions and the following disclaimer.
//
// 2. Redistributions in binary form must reproduce the above
//    copyright notice, this list of conditions and the following
//    disclaimer in the documentation and/or other materials
//    provided with the distribution.
//
// 3. All advertising materials mentioning features or use of this
//    software must display the following acknowledgement:
//
//    This product includes software developed by Morgan McColl.
//
// 4. Neither the name of the author nor the names of contributors
//    may be used to endorse or promote products derived from this
//    software without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
// "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
// LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
// A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER
// OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
// PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
// PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
// LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
// NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
// SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// -----------------------------------------------------------------------
// This program is free software; you can redistribute it and/or
// modify it under the above terms or under the terms of the GNU
// General Public License as published by the Free Software Foundation;
// either version 2 of the License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program; if not, see http://www.gnu.org/licenses/
// or write to the Free Software Foundation, Inc., 51 Franklin Street,
// Fifth Floor, Boston, MA  02110-1301, USA.
//

import Testing
@testable import VHDLMachines
import VHDLParsing

/// Test class for `AsynchronousBlock` extensions.
@Suite
struct AsynchronousBlockTests {

    /// Test machine initialiser.
    @Test
    func testMachineInit() {
        let machine = Machine.testMachine()
        let result = AsynchronousBlock(machine: machine)
        guard let code = SynchronousBlock(machine: machine) else {
            Issue.record("invalid data.")
            return
        }
        #expect(
            result == .process(block: ProcessBlock(sensitivityList: [.clk], code: code))
        )
    }

    /// Test format with user code.
    @Test
    func testMachineInitWithUserCode() {
        var machine = Machine.testMachine()
        let xAssignment = AsynchronousBlock.statement(
            statement: .assignment(
                name: .variable(reference: .variable(name: .x)),
                value: .expression(value: .literal(value: .bit(value: .high)))
            )
        )
        machine.architectureBody = xAssignment
        let result = AsynchronousBlock(machine: machine)
        guard
            let code = SynchronousBlock(machine: machine),
            let comment = Comment(rawValue: "-- User-Specific Code for Architecture Body")
        else {
            Issue.record("invalid data.")
            return
        }
        #expect(
            result
                == .blocks(blocks: [
                    .statement(statement: .comment(value: comment)),
                    xAssignment,
                    .process(block: ProcessBlock(sensitivityList: [.clk], code: code)),
                ])
        )
        machine.drivingClock = -1
        #expect(AsynchronousBlock(machine: machine) == nil)
    }

    /// Test replacing variables in blocks and statements.
    @Test
    func testReplaceBlocksAndStatements() {
        let original = AsynchronousBlock.blocks(blocks: [
            .statement(
                statement: .assignment(
                    name: .variable(reference: .variable(name: .x)),
                    value: .expression(
                        value: .reference(variable: .variable(reference: .variable(name: .y)))
                    )
                )
            ),
            .statement(
                statement: .assignment(
                    name: .variable(reference: .variable(name: .y)),
                    value: .expression(value: .literal(value: .bit(value: .high)))
                )
            ),
        ])
        let expected = AsynchronousBlock.blocks(blocks: [
            .statement(
                statement: .assignment(
                    name: .variable(reference: .variable(name: .xs)),
                    value: .expression(
                        value: .reference(variable: .variable(reference: .variable(name: .y)))
                    )
                )
            ),
            .statement(
                statement: .assignment(
                    name: .variable(reference: .variable(name: .y)),
                    value: .expression(value: .literal(value: .bit(value: .high)))
                )
            ),
        ])
        #expect(AsynchronousBlock(block: original, replacing: .x, with: .xs) == expected)
    }

    /// Test replacing variables in a process block's sensitivity list and code.
    @Test
    func testReplaceProcessBlock() {
        let x = Expression.reference(variable: .variable(reference: .variable(name: .x)))
        let xs = Expression.reference(variable: .variable(reference: .variable(name: .xs)))
        let original = AsynchronousBlock.process(
            block: ProcessBlock(
                sensitivityList: [.x, .y],
                code: .statement(
                    statement: .assignment(
                        name: .variable(reference: .variable(name: .y)),
                        value: x
                    )
                )
            )
        )
        let expected = AsynchronousBlock.process(
            block: ProcessBlock(
                sensitivityList: [.xs, .y],
                code: .statement(
                    statement: .assignment(
                        name: .variable(reference: .variable(name: .y)),
                        value: xs
                    )
                )
            )
        )
        #expect(AsynchronousBlock(block: original, replacing: .x, with: .xs) == expected)
    }

    // swiftlint:disable function_body_length

    /// Test replacing variables in component port and generic maps.
    @Test
    func testReplaceComponentMaps() {
        let x = Expression.reference(variable: .variable(reference: .variable(name: .x)))
        let xs = Expression.reference(variable: .variable(reference: .variable(name: .xs)))
        let component = ComponentInstantiation(
            label: .pingMachine,
            name: .pongMachine,
            port: PortMap(variables: [
                VariableMap(
                    lhs: .variable(reference: .variable(name: .x)),
                    rhs: .expression(value: x)
                ),
                VariableMap(
                    lhs: .variable(reference: .variable(name: .y)),
                    rhs: .open
                ),
            ]),
            generic: GenericMap(variables: [
                GenericVariableMap(
                    lhs: .variable(reference: .variable(name: .g)),
                    rhs: x
                )
            ])
        )
        let expected = ComponentInstantiation(
            label: .pingMachine,
            name: .pongMachine,
            port: PortMap(variables: [
                VariableMap(
                    lhs: .variable(reference: .variable(name: .x)),
                    rhs: .expression(value: xs)
                ),
                VariableMap(
                    lhs: .variable(reference: .variable(name: .y)),
                    rhs: .open
                ),
            ]),
            generic: GenericMap(variables: [
                GenericVariableMap(
                    lhs: .variable(reference: .variable(name: .g)),
                    rhs: xs
                )
            ])
        )
        #expect(
            AsynchronousBlock(block: .component(block: component), replacing: .x, with: .xs)
                == .component(block: expected)
        )

        let componentWithoutGenerics = ComponentInstantiation(
            label: .pingMachine,
            name: .pongMachine,
            port: PortMap(variables: [])
        )
        #expect(
            AsynchronousBlock(
                block: .component(block: componentWithoutGenerics),
                replacing: .x,
                with: .xs
            ) == .component(block: componentWithoutGenerics)
        )
    }

    // swiftlint:enable function_body_length

    /// Test replacing variables in function and generate blocks.
    @Test
    func testReplaceFunctionAndGenerateBlocks() {
        let x = Expression.reference(variable: .variable(reference: .variable(name: .x)))
        let xs = Expression.reference(variable: .variable(reference: .variable(name: .xs)))
        let function = FunctionImplementation(
            name: .g,
            arguments: [],
            returnType: .alias(name: .y),
            body: .statement(statement: .returns(value: x))
        )
        let expectedFunction = FunctionImplementation(
            name: .g,
            arguments: [],
            returnType: .alias(name: .y),
            body: .statement(statement: .returns(value: xs))
        )
        #expect(
            AsynchronousBlock(block: .function(block: function), replacing: .x, with: .xs)
                == .function(block: expectedFunction)
        )

        let generate = GenerateBlock.forLoop(
            block: ForGenerate(
                label: .g,
                iterator: .z,
                range: .to(lower: x, upper: .reference(variable: .variable(reference: .variable(name: .y)))),
                body: .statement(
                    statement: .assignment(
                        name: .variable(reference: .variable(name: .z)),
                        value: .expression(value: x)
                    )
                )
            )
        )
        let expectedGenerate = GenerateBlock.forLoop(
            block: ForGenerate(
                label: .g,
                iterator: .z,
                range: .to(lower: xs, upper: .reference(variable: .variable(reference: .variable(name: .y)))),
                body: .statement(
                    statement: .assignment(
                        name: .variable(reference: .variable(name: .z)),
                        value: .expression(value: xs)
                    )
                )
            )
        )
        #expect(
            AsynchronousBlock(block: .generate(block: generate), replacing: .x, with: .xs)
                == .generate(block: expectedGenerate)
        )
    }

}
