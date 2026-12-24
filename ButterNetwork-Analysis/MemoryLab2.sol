// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/// @title MemoryLab
/// @notice Butter Router 内存漏洞原理教学实验
/// @dev 只在 Remix VM 中运行
contract MemoryLab {

    // 实验一：正常的 mstore
    function normalMstore()
        external
        pure
        returns (
            uint256 freePtrBefore,
            uint256 freePtrAfter,
            uint256 destination,
            bytes32 stored
        )
    {
        bytes memory payload = new bytes(64);

        assembly {
            let p := payload

            freePtrBefore := mload(0x40)

            // 正常写入 bytes 数据区域
            destination := add(p, 0x24)
            mstore(destination, 0x123456)

            stored := mload(destination)

            freePtrAfter := mload(0x40)
        }
    }

    // 实验二：模拟 Butter 的超大 offset 回绕
    function wraparoundAndOverlap()
        external
        pure
        returns (
            uint256 payloadPointer,
            uint256 offset,
            uint256 destination,
            uint256 freePtrBefore,
            uint256 freePtrAfterOverwrite,
            uint256 secondPointer,
            uint256 payloadByte0After,
            uint256 payloadByte32After,
            uint256 secondByte0
        )
    {
        // 第一次分配 64 字节
        bytes memory payload = new bytes(64);

        payload[0] = 0x11;
        payload[32] = 0x22;

        assembly {
            let p := payload

            payloadPointer := p
            freePtrBefore := mload(0x40)

            // 模拟攻击者构造的 offset
            // 256 位减法会发生回绕
            offset := sub(0x40, p)

            // 最终写入地址应当是 0x40
            destination := add(p, offset)

            // 教学用数值：让 Free Memory Pointer
            // 指向 payload 的数据起始位置
            let teachingAmount := add(p, 0x20)

            // 对应 Butter 的 mstore 操作
            mstore(destination, teachingAmount)

            freePtrAfterOverwrite := mload(0x40)
        }

        // 第二次分配：使用被破坏的 Free Memory Pointer
        bytes memory second = new bytes(32);

        second[0] = 0xBB;

        assembly {
            secondPointer := second
        }

        // 检查原对象和新对象的数据
        payloadByte0After = uint256(uint8(payload[0]));
        payloadByte32After = uint256(uint8(payload[32]));
        secondByte0 = uint256(uint8(second[0]));
    }
}
