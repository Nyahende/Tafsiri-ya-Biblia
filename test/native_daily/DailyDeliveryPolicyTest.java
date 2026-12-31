package com.nyahende.tafsiriyabiblia;

public final class DailyDeliveryPolicyTest {
    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
        System.out.println("PASS: " + message);
    }

    public static void main(String[] args) {
        long due = 1_800_000_000_000L;
        check(!DailyDeliveryPolicy.shouldDeliver(false, due, due - 1), "Never deliver early");
        check(DailyDeliveryPolicy.shouldDeliver(false, due, due), "Deliver at target time");
        check(DailyDeliveryPolicy.shouldDeliver(false, due, due + 59 * 60_000), "Accept a delay inside the delivery window");
        check(!DailyDeliveryPolicy.shouldDeliver(false, due, due + 60 * 60_000), "Discard expired alert at the one-hour boundary");
        check(!DailyDeliveryPolicy.shouldDeliver(false, due, due + 5 * 60 * 60_000), "Discard midnight backlog");
        check(!DailyDeliveryPolicy.shouldDeliver(true, due, due + 1000), "Do not display a consumed reminder twice");
    }
}
