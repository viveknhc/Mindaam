import { Injectable, Logger } from '@nestjs/common';
import type { Server } from 'socket.io';

/**
 * Server → client events. The mobile app listens for these on its socket.
 * Keep names stable; the app branches on them.
 */
export type RealtimeEvent =
  | {
      type: 'call:incoming';
      callId: string;
      callerId: string;
      callerName: string | null;
      callType: 'AUDIO' | 'VIDEO';
    }
  | {
      type: 'call:accepted';
      callId: string;
      channelName: string;
      rtcToken: string;
      appId: string;
    }
  | { type: 'call:declined'; callId: string }
  | { type: 'call:cancelled'; callId: string }
  | { type: 'call:missed'; callId: string }
  | {
      type: 'call:ended';
      callId: string;
      reason: string;
      billedMinutes: number;
      coinsCharged: number;
      hostEarningPaise: number;
    }
  | {
      type: 'call:charged';
      callId: string;
      minute: number;
      coinBalance: number;
    }
  | {
      type: 'call:low-balance';
      callId: string;
      coinBalance: number;
      secondsLeft: number;
    }
  | { type: 'wallet:updated'; coinBalance: number }
  | { type: 'earnings:updated'; earningsPaise: number }
  | { type: 'host:status'; hostId: string; online: boolean; busy: boolean }
  | { type: 'account:suspended'; reason: string };

export const userRoom = (userId: string) => `user:${userId}`;
export const CALLERS_ROOM = 'callers';

@Injectable()
export class RealtimeService {
  private server?: Server;
  private readonly logger = new Logger('Realtime');

  attach(server: Server): void {
    this.server = server;
  }

  toUser(userId: string, event: RealtimeEvent): void {
    if (!this.server) return;
    this.server.to(userRoom(userId)).emit(event.type, event);
  }

  toCallers(event: RealtimeEvent): void {
    if (!this.server) return;
    this.server.to(CALLERS_ROOM).emit(event.type, event);
  }

  isUserConnected(userId: string): Promise<boolean> {
    if (!this.server) return Promise.resolve(false);
    return this.server
      .in(userRoom(userId))
      .fetchSockets()
      .then((s) => s.length > 0)
      .catch((err: unknown) => {
        this.logger.warn({ err }, 'fetchSockets failed');
        return false;
      });
  }
}
