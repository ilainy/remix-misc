// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/// @title MemoryLab
/// @notice 学习 Solidity 的 Free Memory Pointer 和 mstore
/// @dev 仅供 Remix VM 本地教学实验使用
contract MemoryLab {

    // 实验一：正常使用 mstore
    function normalMstore()
        external
        pure
        returns (
            uint256 freePtrBefore,
            uint256 freePtrAfter,
            bytes32 stored
        )
    {
        assembly {
            // 读取当前 Free Memory Pointer
            freePtrBefore := mload(0x40)

            // 在当前空闲内存位置写入一个数值
            let p := mload(0x40)
            mstore(p, 0x123456)

            // 读取刚刚写入的数据
            stored := mload(p)

            // 再次检查 Free Memory Pointer
            freePtrAfter := mload(0x40)
        }
    }

    // 实验二：直接覆盖 Free Memory Pointer
    function overwriteFreeMemoryPointer()
        external
        pure
        returns (
            uint256 beforePtr,
            uint256 afterPtr
        )
    {
        assembly {
            beforePtr := mload(0x40)

            // 故意把 Free Memory Pointer 改成 0x100
            mstore(0x40, 0x100)

            afterPtr := mload(0x40)
        }
    }

    // 实验三：破坏指针后，再次分配内存
    function demonstrateOverlap()
        external
        pure
        returns (
            bytes memory first,
            bytes memory second,
            uint256 firstPointer,
            uint256 secondPointer
        )
    {
        // 第一次分配 32 字节
        first = new bytes(32);

        // first 的第一个字节设置为 0x11
        first[0] = 0x11;

        assembly {
            firstPointer := first

            // 故意把空闲指针退回 first 的起始地址
            mstore(0x40, first)
        }

        // 第二次分配时，会重复使用 first 所在的内存
        second = new bytes(32);

        // 修改第二个对象的第一个字节
        second[0] = 0xBB;

        assembly {
            secondPointer := second
        }
    }
}
