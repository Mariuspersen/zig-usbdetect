const std = @import("std");

pub fn get() type {
    const info = @typeInfo(c_ulong);
    var fields_values: [info.int.bits]c_ulong = undefined;
    var field_names: [info.int.bits][]const u8 = undefined;
    for (&fields_values,&field_names,0..) |*value, *name,i| {
        const char = 'A' + i;
        name.* = &.{ char };
        value.* = @shlExact(1, i);
    }
    return @Enum(c_ulong,.exhaustive,&field_names,&fields_values);
}