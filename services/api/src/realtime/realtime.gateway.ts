import { Logger } from '@nestjs/common';
import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayInit,
  SubscribeMessage,
  WebSocketGateway,
} from '@nestjs/websockets';
import type { Server, Socket } from 'socket.io';
import { TokenService } from '../auth/token.service';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { CallsService } from '../calls/calls.service';
import { CALLERS_ROOM, RealtimeService, userRoom } from './realtime.service';

interface SocketData {
  userId: string;
  gender: 'MALE' | 'FEMALE' | null;
}

/**
 * One socket per signed-in app. Clients authenticate with
 * `io(url, { auth: { token: <access token> } })`.
 * Client → server messages: `presence:heartbeat`, `call:heartbeat`.
 */
@WebSocketGateway({ cors: { origin: true }, transports: ['websocket'] })
export class RealtimeGateway implements OnGatewayInit, OnGatewayConnection {
  private readonly logger = new Logger('Gateway');

  constructor(
    private readonly realtime: RealtimeService,
    private readonly tokens: TokenService,
    private readonly prisma: PrismaService,
    private readonly presence: PresenceService,
    private readonly calls: CallsService,
  ) {}

  afterInit(server: Server): void {
    this.realtime.attach(server);
  }

  async handleConnection(client: Socket): Promise<void> {
    try {
      const token = (client.handshake.auth as { token?: string })?.token ?? '';
      const claims = this.tokens.verifyAccess(token);
      if (claims.typ !== 'user') throw new Error('not a user token');
      const user = await this.prisma.user.findUnique({
        where: { id: claims.sub },
        select: { id: true, gender: true, status: true },
      });
      if (!user || user.status === 'DELETED' || user.status === 'BLOCKED')
        throw new Error('inactive');
      (client.data as SocketData) = { userId: user.id, gender: user.gender };
      await client.join(userRoom(user.id));
      if (user.gender === 'MALE') await client.join(CALLERS_ROOM);
    } catch (err) {
      this.logger.debug({ err }, 'socket rejected');
      client.emit('auth:error', { code: 'UNAUTHENTICATED' });
      client.disconnect(true);
    }
  }

  @SubscribeMessage('presence:heartbeat')
  async presenceHeartbeat(
    @ConnectedSocket() client: Socket,
  ): Promise<{ online: boolean }> {
    const { userId } = client.data as SocketData;
    return { online: await this.presence.heartbeat(userId) };
  }

  @SubscribeMessage('call:heartbeat')
  async callHeartbeat(
    @ConnectedSocket() client: Socket,
    @MessageBody() body: { callId?: string },
  ): Promise<{ ok: boolean }> {
    const { userId } = client.data as SocketData;
    if (!body?.callId) return { ok: false };
    return { ok: await this.calls.heartbeat(userId, body.callId) };
  }
}
