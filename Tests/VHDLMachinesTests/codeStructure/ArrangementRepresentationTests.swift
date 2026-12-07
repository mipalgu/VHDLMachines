// ArrangementRepresentationTests.swift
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

import Foundation

import Testing
@testable import VHDLMachines
import VHDLParsing

// swiftlint:disable type_body_length

/// Test class for ``ArrangementRepresentation``.
@Suite
struct ArrangementRepresentationTests {

    /// A test arrangement.
    var arrangement: Arrangement

    /// The architecture of `arrangement`.
    var architecture: Architecture {
        // swiftlint:disable force_unwrapping
        Architecture(
            arrangement: arrangement,
            machines: machinesDictionary,
            name: .arrangement1,
            subArrangements: [:]
        )!
        // swiftlint:enable force_unwrapping
    }

    /// The entity of the arrangement.
    var entity: Entity {
        // swiftlint:disable:next force_unwrapping
        Entity(arrangement: arrangement, name: .arrangement1)!
    }

    /// The expected representation.
    var expected: ArrangementRepresentation {
        ArrangementRepresentation(
            name: .arrangement1,
            arrangement: arrangement,
            machines: machines,
            entity: entity,
            architecture: architecture,
            includes: includes,
            subArrangements: []
        )
    }

    // swiftlint:disable force_unwrapping

    /// The includes in the representation.
    var includes: [Include] {
        [
            .library(value: VariableName(rawValue: "IEEE")!),
            .include(statement: UseStatement(rawValue: "use IEEE.std_logic_1164.all;")!),
            .include(statement: UseStatement(rawValue: "use IEEE.math_real.all;")!),
        ]
    }

    // swiftlint:enable force_unwrapping

    /// An array of machine representations.
    var machines: [MachineRepresentation] {
        arrangement.machines.sorted { $0.key.name < $1.key.name }
            .compactMap {
                MachineRepresentation(machine: $0.value.machine, name: $0.key.type)
            }
    }

    /// A dictionary of `machines`.
    var machinesDictionary: [VariableName: MachineRepresentation] {
        Dictionary(
            uniqueKeysWithValues: machines.map {
                ($0.entity.name, $0)
            }
        )
    }

    /// The representation of `arrangement`.
    var representation: ArrangementRepresentation {
        // swiftlint:disable:next force_unwrapping
        ArrangementRepresentation(arrangement: arrangement, name: .arrangement1)!
    }

    /// An arrangement containing `arrangement` as a child.
    var arrangementWithSubArrangement: Arrangement {
        // swiftlint:disable force_unwrapping
        let instance = ArrangementInstance(
            name: VariableName(rawValue: "subArrangement")!,
            type: .arrangement1
        )
        let mapping = ArrangementMapping(
            arrangement: arrangement,
            with: [
                VariableMapping(source: .clk, destination: .clk),
                VariableMapping(source: .y, destination: .y),
            ]
        )!
        return Arrangement(
            mappings: [:],
            externalSignals: [PortSignal(type: .stdLogic, name: .y, mode: .output)],
            signals: [],
            clocks: [Clock(name: .clk, frequency: 50, unit: .MHz)],
            arrangements: [instance: mapping]
        )!
        // swiftlint:enable force_unwrapping
    }

    /// Initialise the arrangement before every test.
    init() {
        self.arrangement = .testArrangement
    }

    /// Test arrangement.
    @Test
    func testArrangement() {
        #expect(representation.architecture == expected.architecture)
        #expect(representation.entity == expected.entity)
        #expect(representation.includes == expected.includes)
        #expect(representation.machines as? [MachineRepresentation] == machines)
        #expect(representation.name == expected.name)
        #expect(representation.arrangement == expected.arrangement)
        #expect(
            representation.file
                == VHDLFile(
                    architectures: [expected.architecture],
                    entities: [expected.entity],
                    includes: expected.includes
                )
        )
    }

    /// Test the public initialiser creates sub-arrangement representations.
    @Test
    func testSubArrangementRepresentations() {
        let parentArrangement = arrangementWithSubArrangement
        guard
            let parentRepresentation = ArrangementRepresentation(
                arrangement: parentArrangement,
                name: .arrangement1
            )
        else {
            Issue.record("Failed to create arrangement representation with a sub-arrangement.")
            return
        }
        #expect(parentRepresentation.subArrangements.count == 1)
        #expect(parentRepresentation.subArrangements.first?.name == .arrangement1)
        #expect(parentRepresentation.subArrangements.first?.arrangement == arrangement)
    }

    /// Test the public initialiser fails if a sub-arrangement cannot be represented.
    @Test
    func testSubArrangementRepresentationFailureReturnsNil() {
        #expect(
            ArrangementRepresentation(
                arrangement: arrangementWithSubArrangement,
                name: .arrangement1
            ) { _, _ in nil } == nil
        )
    }

    /// Test equal representations behave correctly in a hash-based collection.
    @Test
    func testHashableConformance() {
        let parentArrangement = arrangementWithSubArrangement
        guard
            let first = ArrangementRepresentation(arrangement: parentArrangement, name: .arrangement1),
            let second = ArrangementRepresentation(arrangement: parentArrangement, name: .arrangement1)
        else {
            Issue.record("Failed to create arrangement representations for Hashable test.")
            return
        }
        #expect(first == second)
        #expect(Set([first, second]).count == 1)
    }

    /// Test encoding and decoding preserves nested arrangement representations.
    @Test
    func testCodableConformance() throws {
        let parentArrangement = arrangementWithSubArrangement
        guard
            let representation = ArrangementRepresentation(
                arrangement: parentArrangement,
                name: .arrangement1
            )
        else {
            Issue.record("Failed to create arrangement representation for Codable test.")
            return
        }
        let data = try JSONEncoder().encode(representation)
        let decoded = try JSONDecoder().decode(ArrangementRepresentation.self, from: data)
        #expect(decoded == representation)
        #expect(decoded.subArrangements.count == 1)
        #expect(decoded.subArrangements.first?.arrangement == arrangement)
    }

    /// Test property init sets stored-properties correctly.
    @Test
    func testPropertyInit() {
        #expect(expected.name == .arrangement1)
        #expect(expected.arrangement == arrangement)
        #expect(expected.machines as? [MachineRepresentation] == machines)
        #expect(expected.architecture == architecture)
        #expect(expected.entity == entity)
        #expect(expected.includes == includes)
    }

    /// Test the public init detects invalid variable mappings in arrangement.
    @Test
    func testInvalidVariableMappingsReturnsNil() {
        let arrangement2 = Arrangement(
            machines: arrangement.machines,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals + [LocalSignal(type: .stdLogic, name: .clk)],
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        #expect(ArrangementRepresentation(arrangement: arrangement2, name: .arrangement1) == nil)
        var mappings = arrangement.machines
        mappings[LLFSMInstance(name: .pingMachine, type: .pingMachine)] = MachineMapping(
            machine: PingPongArrangement().pingMachine,
            mappings: [
                VariableMapping(source: .clk, destination: .clk),
                VariableMapping(source: .a, destination: .ping),
                VariableMapping(source: .pong, destination: .pong),
            ]
        )
        let arrangement3 = Arrangement(
            machines: mappings,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        #expect(ArrangementRepresentation(arrangement: arrangement3, name: .arrangement1) == nil)
    }

    /// Test the public init detects invalid machine creation.
    @Test
    func testPublicInitReturnsNilWhenMachinesAreNotCreated() {
        let arrangement2 = Arrangement(
            machines: arrangement.machines,
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        #expect(
            ArrangementRepresentation(arrangement: arrangement2, name: .arrangement1) { _, _ in nil } == nil
        )
    }

    /// Test that the representation returns nil when the architecture isn't created.
    @Test
    func testInvalidArchitectureReturnsNil() {
        #expect(
            ArrangementRepresentation(arrangement: arrangement, name: .arrangement1) { machine, _ in
                MachineRepresentation(machine: machine, name: .pingMachine)
            } == nil
        )
    }

    // swiftlint:disable function_body_length

    /// The Raw VHDL is generated correctly.
    @Test
    func testRawVHDL() {
        guard
            let pingMapping = arrangement.machines[LLFSMInstance(name: .pingMachine, type: .pingMachine)],
            let pongMapping = arrangement.machines[LLFSMInstance(name: .pongMachine, type: .pongMachine)]
        else {
            Issue.record("Failed to find machine mappings for sub-arrangements.")
            return
        }
        let pingMachineInstance = LLFSMInstance(name: .pingMachine, type: .pingMachine)
        let pongMachineInstance = LLFSMInstance(name: .pongMachine, type: .pongMachine)
        let pingSubArrangement = Arrangement(
            machines: [pingMachineInstance: pingMapping],
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        let pongSubArrangement = Arrangement(
            machines: [pongMachineInstance: pongMapping],
            externalSignals: arrangement.externalSignals,
            signals: arrangement.signals,
            clocks: arrangement.clocks,
            arrangements: [:]
        )
        // swiftlint:disable force_unwrapping
        let pingSubArrangementInstance = ArrangementInstance(
            name: .x,
            type: VariableName(rawValue: "PingSubArrangement")!
        )
        let pongSubArrangementInstance = ArrangementInstance(
            name: .xx,
            type: VariableName(rawValue: "PongSubArrangement")!
        )
        // swiftlint:enable force_unwrapping
        let parentPingInstance = LLFSMInstance(name: .testMachine, type: .pingMachine)
        let parentPongInstance = LLFSMInstance(name: .state0, type: .pongMachine)
        guard
            let pingSubMapping = ArrangementMapping(
                arrangement: pingSubArrangement,
                with: [
                    VariableMapping(source: .clk, destination: .clk),
                    VariableMapping(source: .y, destination: .y),
                ]
            ),
            let pongSubMapping = ArrangementMapping(
                arrangement: pongSubArrangement,
                with: [
                    VariableMapping(source: .clk, destination: .clk),
                    VariableMapping(source: .y, destination: .y),
                ]
            ),
            let parentArrangement = Arrangement(
                mappings: [
                    parentPingInstance: pingMapping,
                    parentPongInstance: pongMapping,
                ],
                externalSignals: arrangement.externalSignals,
                signals: arrangement.signals,
                clocks: arrangement.clocks,
                arrangements: [
                    pingSubArrangementInstance: pingSubMapping,
                    pongSubArrangementInstance: pongSubMapping,
                ]
            ),
            let parentRepresentation = ArrangementRepresentation(
                arrangement: parentArrangement,
                name: .arrangement1
            )
        else {
            Issue.record("Failed to create arrangement representation with a sub-arrangement.")
            return
        }
        let file = parentRepresentation.file.rawValue
        let expected = """
            library IEEE;
            use IEEE.std_logic_1164.all;
            use IEEE.math_real.all;

            entity Arrangement1 is
                port(
                    clk: in std_logic;
                    y: out std_logic
                );
            end Arrangement1;

            architecture Behavioral of Arrangement1 is
                signal ping: std_logic;
                signal pong: std_logic;
                component PingMachine is
                    port(
                        clk: in std_logic;
                        EXTERNAL_ping: out std_logic;
                        EXTERNAL_pong: in std_logic
                    );
                end component;
                component PingSubArrangement is
                    port(
                        clk: in std_logic;
                        y: out std_logic
                    );
                end component;
                component PongMachine is
                    port(
                        clk: in std_logic;
                        EXTERNAL_ping: in std_logic;
                        EXTERNAL_pong: out std_logic
                    );
                end component;
                component PongSubArrangement is
                    port(
                        clk: in std_logic;
                        y: out std_logic
                    );
                end component;
            begin
                TestMachine: component PingMachine port map (
                    clk => clk,
                    EXTERNAL_ping => ping,
                    EXTERNAL_pong => pong
                );
                State0: component PongMachine port map (
                    clk => clk,
                    EXTERNAL_ping => ping,
                    EXTERNAL_pong => pong
                );
                x: component PingSubArrangement port map (
                    clk => clk,
                    y => y
                );
                xx: component PongSubArrangement port map (
                    clk => clk,
                    y => y
                );
            end Behavioral;

            """
        #expect(file == expected)
    }

    // swiftlint:enable function_body_length

}

// swiftlint:enable type_body_length
