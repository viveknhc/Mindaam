import { PipeTransform } from '@nestjs/common';
import type { ZodTypeAny, z } from 'zod';

/**
 * Validates a request body / query with a zod schema. Zod errors are turned
 * into VALIDATION_FAILED responses by the global exception filter.
 */
export class ZodPipe<S extends ZodTypeAny> implements PipeTransform {
  constructor(private readonly schema: S) {}

  transform(value: unknown): z.infer<S> {
    return this.schema.parse(value) as z.infer<S>;
  }
}
