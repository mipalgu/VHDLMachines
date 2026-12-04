// ArchitectureTests.swift
// VHDLMachines
//
// Created by Morgan McColl.
// Copyright © 2024 Morgan McColl. All rights reserved.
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

import Testing
@testable import VHDLMachines
import VHDLParsing

// swiftlint:disable type_body_length

/// Test class for `Architecture` extensions.
@Suite
struct ArchitectureTests {

    /// A `ping` component.
    let pingComponent = ComponentInstantiation(
        label: .pingMachine,
        name: .pingMachine,
        port: PortMap(variables: [
            VariableMap(
                lhs: .variable(reference: .variable(name: .clk)),
                rhs: .expression(
                    value: .reference(
                        variable: .variable(reference: .variable(name: .clk))
                    )
                )
            ),
            VariableMap(
                lhs: .variable(reference: .variable(name: .externalPing)),
                rhs: .expression(
                    value: .reference(
                        variable: .variable(reference: .variable(name: .ping))
                    )
                )
            ),
            VariableMap(
                lhs: .variable(reference: .variable(name: .externalPong)),
                rhs: .expression(
                    value: .reference(
                        variable: .variable(reference: .variable(name: .pong))
                    )
                )
            ),
        ])
    )

    /// An instance of a ping machine.
    var pingInstance: AsynchronousBlock {
        .component(block: pingComponent)
    }

    /// An instance of the pong machine.
    let pongInstance = AsynchronousBlock.component(
        block: ComponentInstantiation(
            label: .pongMachine,
            name: .pongMachine,
            port: PortMap(variables: [
                VariableMap(
                    lhs: .variable(reference: .variable(name: .clk)),
                    rhs: .expression(
                        value: .reference(
                            variable: .variable(reference: .variable(name: .clk))
                        )
                    )
                ),
                VariableMap(
                    lhs: .variable(reference: .variable(name: .externalPing)),
                    rhs: .expression(
                        value: .reference(
                            variable: .variable(reference: .variable(name: .ping))
                        )
                    )
                ),
                VariableMap(
                    lhs: .variable(reference: .variable(name: .externalPong)),
                    rhs: .expression(
                        value: .reference(
                            variable: .variable(reference: .variable(name: .pong))
                        )
                    )
                ),
            ])
        )
    )

    /// A test arrangement.
    var arrangement: Arrangement

    /// The machine representations in `arrangement`.
    var machineRepresentations: [VariableName: MachineRepresentation] {
        Dictionary(
            uniqueKeysWithValues: arrangement.machines.map {
                // swiftlint:disable:next force_unwrapping
                ($0.name, MachineRepresentation(machine: $1.machine, name: $0.type)!)
            }
        )
    }

    /// Initialise test data before every test.
    init() {
        arrangement = Arrangement.testArrangement
    }

    /// Test the architecture is created correctly in arrangement init.
    @Test
    func testArrangementInit() {
        guard
            let architecture = Architecture(
                arrangement: arrangement,
                machines: machineRepresentations,
                name: .arrangement1,
                subArrangements: [:]
            ),
            let pingMachine = machineRepresentations[.pingMachine],
            let pongMachine = machineRepresentations[.pongMachine]
        else {
            Issue.record("Architecture could not be created.")
            return
        }
        let signalStatements = arrangement.signals.map { HeadStatement.definition(value: .signal(value: $0)) }
        let machineDefinitions = [
            HeadStatement.definition(
                value: .component(
                    value: ComponentDefinition(name: .pingMachine, port: pingMachine.entity.port)
                )
            ),
            HeadStatement.definition(
                value: .component(
                    value: ComponentDefinition(name: .pongMachine, port: pongMachine.entity.port)
                )
            ),
        ]
        #expect(architecture.head == ArchitectureHead(statements: signalStatements + machineDefinitions))
        let mappings = AsynchronousBlock.blocks(blocks: [pingInstance, pongInstance])
        #expect(architecture.body == mappings)
        #expect(architecture.entity == .arrangement1)
        #expect(architecture.name == .behavioral)
    }

    /// Test the architecture instantiates and maps sub-arrangements after machines.
    @Test
    func testArrangementInitWithSubArrangement() {
        let childArrangement = Arrangement.testArrangement
        guard
            let childMapping = ArrangementMapping(
                arrangement: childArrangement,
                with: [
                    VariableMapping(source: .clk, destination: .clk),
                    VariableMapping(source: .y, destination: .y),
                ]
            )
        else {
            Issue.record("Failed to create mapping for the sub-arrangement.")
            return
        }
        let childInstance = ArrangementInstance(name: .testMachine, type: .arrangement1)
        let parentArrangement = Arrangement(
            machines: arrangement.machines,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [childInstance: childMapping]
        )
        guard
            let childRepresentation = ArrangementRepresentation(
                arrangement: childArrangement,
                name: childInstance.type
            ),
            let architecture = Architecture(
                arrangement: parentArrangement,
                machines: machineRepresentations,
                name: .arrangement1,
                subArrangements: [childInstance.name: childRepresentation]
            )
        else {
            Issue.record("Failed to create architecture with a sub-arrangement.")
            return
        }
        let childBlock = AsynchronousBlock.component(
            block: ComponentInstantiation(
                label: childInstance.name,
                name: childRepresentation.entity.name,
                port: PortMap(variables: [
                    VariableMap(name: .clk, mapping: childMapping),
                    VariableMap(name: .y, mapping: childMapping),
                ])
            )
        )
        #expect(architecture.body == .blocks(blocks: [pingInstance, pongInstance, childBlock]))
    }

    /// Test that the architecture generates only unique components.
    @Test
    mutating func testArrangementGeneratesUniqueComponents() {
        var mappings = arrangement.machines
        guard let pingMapping = mappings[LLFSMInstance(name: .pingMachine, type: .pingMachine)] else {
            Issue.record("No ping machine!")
            return
        }
        mappings[LLFSMInstance(name: .pongMachine, type: .pongMachine)] = nil
        mappings[LLFSMInstance(name: .pongMachine, type: .pingMachine)] = pingMapping
        arrangement = Arrangement(
            machines: mappings,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        guard
            let architecture = Architecture(
                arrangement: arrangement,
                machines: machineRepresentations,
                name: .arrangement1,
                subArrangements: [:]
            ),
            let pingMachine = machineRepresentations[.pingMachine]
        else {
            Issue.record("Failed to create architecture!")
            return
        }
        let signalStatements = arrangement.signals.map {
            HeadStatement.definition(value: .signal(value: $0))
        }
        let expectedHead = ArchitectureHead(
            statements: signalStatements + [
                HeadStatement.definition(
                    value: .component(
                        value: ComponentDefinition(name: .pingMachine, port: pingMachine.entity.port)
                    )
                )
            ]
        )
        #expect(architecture.head == expectedHead)
        let ping2Instance = AsynchronousBlock.component(
            block: ComponentInstantiation(
                label: .pongMachine,
                name: pingComponent.name,
                port: pingComponent.port
            )
        )
        let expectedBody = AsynchronousBlock.blocks(blocks: [pingInstance, ping2Instance])
        #expect(architecture.body == expectedBody)
        #expect(architecture.entity == .arrangement1)
        #expect(architecture.name == .behavioral)
    }

    /// Test the architecture generates the correct components with the correct labels.
    @Test
    mutating func testArrangementGeneratesDifferentInstanceNames() {
        guard
            let pingMapping = arrangement.machines[LLFSMInstance(name: .pingMachine, type: .pingMachine)]
        else {
            Issue.record("Failed to find ping mapping!")
            return
        }
        let mappings: [LLFSMInstance: MachineMapping] = [
            LLFSMInstance(name: .testMachine, type: .pingMachine): pingMapping
        ]
        arrangement = Arrangement(
            machines: mappings,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        guard
            let architecture = Architecture(
                arrangement: arrangement,
                machines: machineRepresentations,
                name: .arrangement1,
                subArrangements: [:]
            ),
            let pingMachine = machineRepresentations[.testMachine]
        else {
            Issue.record("Couldn't create architecture!")
            return
        }
        let signalStatements = arrangement.signals.map {
            HeadStatement.definition(value: .signal(value: $0))
        }
        let expectedHead = ArchitectureHead(
            statements: signalStatements + [
                HeadStatement.definition(
                    value: .component(
                        value: ComponentDefinition(name: .pingMachine, port: pingMachine.entity.port)
                    )
                )
            ]
        )
        #expect(architecture.head == expectedHead)
        let component = ComponentInstantiation(
            label: .testMachine,
            name: .pingMachine,
            port: pingComponent.port
        )
        let expectedBody = AsynchronousBlock.component(block: component)
        #expect(architecture.body == expectedBody)
        #expect(architecture.entity == .arrangement1)
        #expect(architecture.name == .behavioral)
    }

    /// Test that the arrangement returns `nil` when the machines don't match the arrangement passed.
    @Test
    func testArrangementInitDetectsDifferentInstances() {
        var machines = machineRepresentations
        machines[.pingMachine] = MachineRepresentation(machine: .testMachine(), name: .testMachine)
        #expect(
            Architecture(
                arrangement: arrangement,
                machines: machines,
                name: .arrangement1,
                subArrangements: [:]
            ) == nil
        )
    }

    /// Test the machines must match the arrangement machines.
    @Test
    func testArrangementInitChecksMachineCount() {
        var machines = machineRepresentations
        machines[.testMachine] = MachineRepresentation(machine: .testMachine(), name: .testMachine)
        #expect(
            Architecture(
                arrangement: arrangement,
                machines: machines,
                name: .arrangement1,
                subArrangements: [:]
            ) == nil
        )
        machines[.pingMachine] = nil
        machines[.testMachine] = nil
        #expect(
            Architecture(
                arrangement: arrangement,
                machines: machines,
                name: .arrangement1,
                subArrangements: [:]
            ) == nil
        )
        #expect(
            Architecture(arrangement: arrangement, machines: [:], name: .arrangement1, subArrangements: [:])
                == nil
        )
    }

    // swiftlint:disable function_body_length

    /// Test arrangement init makes signals open when not mapped.
    @Test
    mutating func testArrangementHandlesSignalsNotMapped() {
        var mappings = arrangement.machines
        mappings[LLFSMInstance(name: .pingMachine, type: .pingMachine)] = MachineMapping(
            machine: PingPongArrangement().pingMachine,
            mappings: []
        )
        arrangement = Arrangement(
            machines: mappings,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        guard
            let architecture = Architecture(
                arrangement: arrangement,
                machines: machineRepresentations,
                name: .arrangement1,
                subArrangements: [:]
            ),
            let pingMachine = machineRepresentations[.pingMachine],
            let pongMachine = machineRepresentations[.pongMachine]
        else {
            Issue.record("Failed to create architecture!")
            return
        }
        let signalStatements = arrangement.signals.map {
            HeadStatement.definition(value: .signal(value: $0))
        }
        let expectedHead = ArchitectureHead(
            statements: signalStatements + [
                HeadStatement.definition(
                    value: .component(
                        value: ComponentDefinition(name: .pingMachine, port: pingMachine.entity.port)
                    )
                ),
                HeadStatement.definition(
                    value: .component(
                        value: ComponentDefinition(name: .pongMachine, port: pongMachine.entity.port)
                    )
                ),
            ]
        )
        #expect(architecture.head == expectedHead)
        let ping2Instance = AsynchronousBlock.component(
            block: ComponentInstantiation(
                label: .pingMachine,
                name: pingComponent.name,
                port: PortMap(variables: [
                    VariableMap(
                        lhs: .variable(reference: .variable(name: .clk)),
                        rhs: .open
                    ),
                    VariableMap(
                        lhs: .variable(reference: .variable(name: .externalPing)),
                        rhs: .open
                    ),
                    VariableMap(
                        lhs: .variable(reference: .variable(name: .externalPong)),
                        rhs: .open
                    ),
                ])
            )
        )
        let expectedBody = AsynchronousBlock.blocks(blocks: [ping2Instance, pongInstance])
        #expect(architecture.body == expectedBody)
        #expect(architecture.entity == .arrangement1)
        #expect(architecture.name == .behavioral)
    }

    // swiftlint:enable function_body_length

    /// Test the arrangement init detects invalid additional mappings.
    @Test
    func testArrangementInitWithAdditionalMappings() {
        var representations = machineRepresentations
        representations[.pongMachine] = nil
        #expect(
            Architecture(
                arrangement: arrangement,
                machines: representations,
                name: .arrangement1,
                subArrangements: [:]
            ) == nil
        )
        representations[.testMachine] = MachineRepresentation(machine: .testMachine(), name: .testMachine)
        #expect(representations[.testMachine] != nil)
        #expect(
            Architecture(
                arrangement: arrangement,
                machines: representations,
                name: .arrangement1,
                subArrangements: [:]
            ) == nil
        )
    }

}

// swiftlint:enable type_body_length
